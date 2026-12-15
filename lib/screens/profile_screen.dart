import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/auth_user.dart';
import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/notifiers/peers_notifier.dart';
import 'package:cordada/screens/auth/auth_error_helper.dart';
import 'package:cordada/theme/app_colors.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _imagePicker = ImagePicker();
  String _selectedLanguage = 'ca';
  DefaultSharePrivacy _selectedPrivacy = DefaultSharePrivacy.club;
  Set<int> _selectedAllowedUserIds = {};
  int? _hydratedUserId;

  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emergencyContactController.dispose();
    super.dispose();
  }

  void _hydrateFromUser(AuthUser user) {
    if (_hydratedUserId == user.id) return;
    _hydratedUserId = user.id;
    _emailController.text = user.email;
    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _phoneController.text = user.telefon;
    _emergencyContactController.text = user.contacteEmergencia;
    _selectedLanguage = user.idioma == 'es' ? 'es' : 'ca';
    _selectedPrivacy = user.shareLocationPermission;
    _selectedAllowedUserIds = user.allowedLocationUserIds.toSet();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context)!;

    final ok = await ref.read(authProvider.notifier).updateProfile(
          email: _emailController.text,
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          telefon: _phoneController.text,
          contacteEmergencia: _emergencyContactController.text,
          idioma: _selectedLanguage,
          shareLocationPermission: _selectedPrivacy,
          allowedLocationUserIds:
              _selectedPrivacy == DefaultSharePrivacy.selectedMembers
                  ? _selectedAllowedUserIds.toList()
                  : const [],
        );

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.profileUpdated)),
      );
    }
  }

  Future<void> _showAvatarOptions(AuthUser user) async {
    final l10n = AppLocalizations.of(context)!;
    final hasAvatar = user.avatarUrl != null && user.avatarUrl!.isNotEmpty;

    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(l10n.takePhotoAction),
              onTap: () => Navigator.of(ctx).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.chooseFromGalleryAction),
              onTap: () => Navigator.of(ctx).pop('gallery'),
            ),
            if (hasAvatar)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  l10n.removePhotoAction,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () => Navigator.of(ctx).pop('remove'),
              ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;

    if (action == 'remove') {
      final ok = await ref.read(authProvider.notifier).removeAvatar();
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.avatarRemoved)),
        );
      }
      return;
    }

    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final picked = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (!mounted || picked == null) return;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      maxWidth: 512,
      maxHeight: 512,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: l10n.cropPhotoTitle,
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: AppColors.primary,
          cropStyle: CropStyle.circle,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: false,
        ),
        IOSUiSettings(
          title: l10n.cropPhotoTitle,
          cropStyle: CropStyle.circle,
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
    if (!mounted || cropped == null) return;

    final ok = await ref.read(authProvider.notifier).uploadAvatar(cropped.path);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.avatarUpdated)),
      );
    }
  }

  String _privacySummaryLabel(AppLocalizations l10n) {
    switch (_selectedPrivacy) {
      case DefaultSharePrivacy.none:
        return l10n.privacyNone;
      case DefaultSharePrivacy.club:
      case DefaultSharePrivacy.everyone:
        return l10n.shareWithAllClub;
      case DefaultSharePrivacy.selectedMembers:
        if (_selectedAllowedUserIds.isEmpty) {
          return l10n.privacyNone;
        }
        return l10n.selectedMembersCount(_selectedAllowedUserIds.length);
    }
  }

  Future<void> _openLocationSharingPopup() async {
    final result = await showDialog<
        ({DefaultSharePrivacy privacy, Set<int> selectedIds})>(
      context: context,
      builder: (ctx) => _LocationSharingPopup(
        initialPrivacy: _selectedPrivacy,
        initialSelectedIds: _selectedAllowedUserIds,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _selectedPrivacy = result.privacy;
        _selectedAllowedUserIds = result.selectedIds;
      });
    }
  }

  Future<void> _confirmLogout() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.logoutConfirmTitle),
        content: Text(l10n.logoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final theme = Theme.of(context);

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    _hydrateFromUser(user);

    final initials = user.displayName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.logoutButton,
            onPressed: authState.isSubmitting ? null : _confirmLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: authState.isSubmitting
                              ? null
                              : () => _showAvatarOptions(user),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CircleAvatar(
                                radius: 34,
                                backgroundColor:
                                    theme.colorScheme.primaryContainer,
                                backgroundImage: user.avatarUrl != null &&
                                        user.avatarUrl!.isNotEmpty
                                    ? NetworkImage(user.avatarUrl!)
                                    : null,
                                child: user.avatarUrl == null ||
                                        user.avatarUrl!.isEmpty
                                    ? Text(
                                        initials.isEmpty ? '?' : initials,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onPrimaryContainer,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : null,
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: theme.colorScheme.surface,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.welcomeUser(user.displayName),
                                style: theme.textTheme.titleLarge,
                              ),
                              Text(
                                '@${user.username}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (authState.errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          resolveAuthErrorMessage(l10n, authState.errorMessage),
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _firstNameController,
                            enabled: !authState.isSubmitting,
                            decoration: InputDecoration(
                              labelText: l10n.firstNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _lastNameController,
                            enabled: !authState.isSubmitting,
                            decoration: InputDecoration(
                              labelText: l10n.lastNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      enabled: !authState.isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: const OutlineInputBorder(),
                        errorText: authState.fieldErrors['email']?.first,
                      ),
                      validator: (v) {
                        final trimmed = v?.trim() ?? '';
                        if (trimmed.isEmpty) return l10n.fieldRequired;
                        if (!trimmed.contains('@') || !trimmed.contains('.')) {
                          return l10n.invalidEmail;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !authState.isSubmitting,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.phoneLabel,
                        prefixIcon: const Icon(Icons.phone_outlined),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emergencyContactController,
                      enabled: !authState.isSubmitting,
                      decoration: InputDecoration(
                        labelText: l10n.emergencyContactLabel,
                        prefixIcon: const Icon(Icons.emergency_outlined),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.privacySectionTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        enabled: !authState.isSubmitting,
                        leading: Icon(
                          Icons.radar_rounded,
                          color: _selectedPrivacy == DefaultSharePrivacy.none
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.primary,
                        ),
                        title: Text(l10n.shareLocationConfigTitle),
                        subtitle: Text(_privacySummaryLabel(l10n)),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _openLocationSharingPopup,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: authState.isSubmitting ? null : _save,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: authState.isSubmitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(l10n.saveChangesButton),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: authState.isSubmitting ? null : _confirmLogout,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        foregroundColor: theme.colorScheme.error,
                      ),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.logoutButton),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationSharingPopup extends ConsumerStatefulWidget {
  final DefaultSharePrivacy initialPrivacy;
  final Set<int> initialSelectedIds;

  const _LocationSharingPopup({
    required this.initialPrivacy,
    required this.initialSelectedIds,
  });

  @override
  ConsumerState<_LocationSharingPopup> createState() =>
      _LocationSharingPopupState();
}

class _LocationSharingPopupState extends ConsumerState<_LocationSharingPopup> {
  late bool _shareWithAllClub;
  late Set<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _shareWithAllClub = widget.initialPrivacy == DefaultSharePrivacy.club ||
        widget.initialPrivacy == DefaultSharePrivacy.everyone;
    _selectedIds = Set<int>.from(widget.initialSelectedIds);
  }

  void _onAccept() {
    final DefaultSharePrivacy privacy;
    if (_shareWithAllClub) {
      privacy = DefaultSharePrivacy.club;
    } else if (_selectedIds.isNotEmpty) {
      privacy = DefaultSharePrivacy.selectedMembers;
    } else {
      privacy = DefaultSharePrivacy.none;
    }
    Navigator.of(context).pop((privacy: privacy, selectedIds: _selectedIds));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final membersAsync = ref.watch(clubMembersProvider);

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.radar_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(l10n.shareLocationConfigTitle)),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _shareWithAllClub,
              title: Text(
                l10n.shareWithAllClub,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onChanged: (val) {
                setState(() {
                  _shareWithAllClub = val ?? false;
                  if (!_shareWithAllClub) {
                    // En desmarcar "tot el grup", deixa buit o les seleccions prèvies
                  }
                });
              },
            ),
            const Divider(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: membersAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    l10n.networkError,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
                data: (members) {
                  if (members.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        l10n.noClubMembersAvailable,
                        style: theme.textTheme.bodySmall,
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: members.length,
                    itemBuilder: (context, index) {
                      final m = members[index];
                      final isChecked =
                          _shareWithAllClub || _selectedIds.contains(m.id);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: isChecked,
                        onChanged: (val) {
                          final checked = val ?? false;
                          setState(() {
                            if (_shareWithAllClub && !checked) {
                              // Passa de "tot el grup" a tots excepte aquest
                              _shareWithAllClub = false;
                              _selectedIds = members
                                  .where((other) => other.id != m.id)
                                  .map((other) => other.id)
                                  .toSet();
                            } else if (checked) {
                              _selectedIds.add(m.id);
                              if (_selectedIds.length == members.length) {
                                _shareWithAllClub = true;
                              }
                            } else {
                              _selectedIds.remove(m.id);
                            }
                          });
                        },
                        secondary: CircleAvatar(
                          radius: 16,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          backgroundImage:
                              m.avatarUrl != null && m.avatarUrl!.isNotEmpty
                                  ? NetworkImage(m.avatarUrl!)
                                  : null,
                          child: m.avatarUrl == null || m.avatarUrl!.isEmpty
                              ? Text(
                                  m.initials,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        title: Text(m.displayName),
                        subtitle: m.clubs.isNotEmpty
                            ? Text(
                                m.clubs.join(', '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _onAccept,
          child: Text(l10n.acceptAction),
        ),
      ],
    );
  }
}
