import 'package:cordada/l10n/app_localizations.dart';

String resolveAuthErrorMessage(AppLocalizations l10n, String? codeOrMessage) {
  switch (codeOrMessage) {
    case 'invalid_credentials':
      return l10n.invalidCredentials;
    case 'network_error':
      return l10n.networkError;
    case 'session_expired':
      return l10n.sessionExpired;
    case 'unexpected_error':
    case null:
    case '':
      return l10n.unexpectedError;
    default:
      return codeOrMessage;
  }
}
