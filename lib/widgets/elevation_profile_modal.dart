import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:cordada/l10n/app_localizations.dart';
import 'package:cordada/models/outing.dart';
import 'package:cordada/services/api_client.dart';
import 'package:cordada/theme/app_colors.dart';

/// Obre un modal amb el perfil d'elevació interactiu d'una sortida.
Future<void> showElevationProfileModal(
  BuildContext context, {
  required Outing outing,
  required Future<Outing> Function() loadDetail,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _ElevationProfileDialog(
      outing: outing,
      loadDetail: loadDetail,
    ),
  );
}

class _ElevationSample {
  final double distanceKm;
  final double altitudeM;

  const _ElevationSample(this.distanceKm, this.altitudeM);
}

class _ElevationProfileDialog extends StatefulWidget {
  final Outing outing;
  final Future<Outing> Function() loadDetail;

  const _ElevationProfileDialog({
    required this.outing,
    required this.loadDetail,
  });

  @override
  State<_ElevationProfileDialog> createState() =>
      _ElevationProfileDialogState();
}

class _ElevationProfileDialogState extends State<_ElevationProfileDialog> {
  late Future<Outing> _detailFuture;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _detailFuture = widget.outing.tracatCoordenades.isNotEmpty
        ? Future.value(widget.outing)
        : widget.loadDetail();
  }

  List<_ElevationSample> _buildSamples(List<List<double>> coords) {
    if (coords.length < 2) return const [];

    final raw = <_ElevationSample>[];
    double accMeters = 0.0;
    raw.add(_ElevationSample(0.0, coords.first.length > 2 ? coords.first[2] : 0.0));

    for (int i = 1; i < coords.length; i++) {
      final prev = coords[i - 1];
      final curr = coords[i];
      accMeters += _haversineMeters(prev[1], prev[0], curr[1], curr[0]);
      final ele = curr.length > 2 ? curr[2] : 0.0;
      raw.add(_ElevationSample(accMeters / 1000.0, ele));
    }

    // Mostreig suau fins a ~180 punts per mantenir 60fps en GPX llargs.
    const maxPoints = 180;
    if (raw.length <= maxPoints) return raw;

    final step = (raw.length - 1) / (maxPoints - 1);
    return List.generate(
      maxPoints,
      (i) => raw[(i * step).round().clamp(0, raw.length - 1)],
    );
  }

  static double _haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const p = math.pi / 180.0;
    final a = 0.5 -
        math.cos((lat2 - lat1) * p) / 2 +
        math.cos(lat1 * p) *
            math.cos(lat2 * p) *
            (1 - math.cos((lon2 - lon1) * p)) /
            2;
    return 12742000 * math.asin(math.sqrt(a.clamp(0.0, 1.0)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Capçalera
              Row(
                children: [
                  Icon(
                    Icons.area_chart_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.elevationProfileTitle,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          widget.outing.titolEfectiu,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.closeAction,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Contingut del perfil
              FutureBuilder<Outing>(
                future: _detailFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    final err = snapshot.error;
                    return SizedBox(
                      height: 180,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: theme.colorScheme.error,
                              size: 40,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              err is ApiException && err.isNetworkError
                                  ? l10n.networkError
                                  : l10n.outingsLoadError,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final detail = snapshot.data ?? widget.outing;
                  final samples = _buildSamples(detail.tracatCoordenades);
                  if (samples.length < 2) {
                    return SizedBox(
                      height: 160,
                      child: Center(
                        child: Text(
                          l10n.noElevationData,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }

                  double minEle = samples.first.altitudeM;
                  double maxEle = samples.first.altitudeM;
                  for (final s in samples) {
                    if (s.altitudeM < minEle) minEle = s.altitudeM;
                    if (s.altitudeM > maxEle) maxEle = s.altitudeM;
                  }
                  final totalKm = detail.ruta.distanciaM != null
                      ? detail.ruta.distanciaM! / 1000.0
                      : samples.last.distanceKm;

                  final activeSample = _selectedIndex != null &&
                          _selectedIndex! >= 0 &&
                          _selectedIndex! < samples.length
                      ? samples[_selectedIndex!]
                      : null;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Resum de mètriques
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          _ProfileStat(
                            label: l10n.distanceLabel,
                            value: '${totalKm.toStringAsFixed(1)} km',
                          ),
                          if (detail.ruta.desnivellPositiuM != null)
                            _ProfileStat(
                              label: l10n.ascentLabel,
                              value: '+${detail.ruta.desnivellPositiuM} m',
                            ),
                          if (detail.ruta.desnivellNegatiuM != null)
                            _ProfileStat(
                              label: l10n.descentLabel,
                              value: '-${detail.ruta.desnivellNegatiuM} m',
                            ),
                          _ProfileStat(
                            label: l10n.minElevationLabel,
                            value: '${minEle.round()} m',
                          ),
                          _ProfileStat(
                            label: l10n.maxElevationLabel,
                            value: '${maxEle.round()} m',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Indicador del punt seleccionat en tocar/arrossegar
                      SizedBox(
                        height: 24,
                        child: activeSample != null
                            ? Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.pill),
                                  ),
                                  child: Text(
                                    '${activeSample.distanceKm.toStringAsFixed(2)} km  ·  ${activeSample.altitudeM.round()} m',
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      // Gràfic interactiu
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const leftPad = 44.0;
                          const rightPad = 12.0;
                          final plotWidth =
                              (constraints.maxWidth - leftPad - rightPad)
                                  .clamp(1.0, double.infinity);

                          void updateSelection(double localX) {
                            final ratio =
                                ((localX - leftPad) / plotWidth).clamp(0.0, 1.0);
                            final idx =
                                (ratio * (samples.length - 1)).round();
                            if (_selectedIndex != idx) {
                              setState(() => _selectedIndex = idx);
                            }
                          }

                          return GestureDetector(
                            onTapDown: (d) => updateSelection(d.localPosition.dx),
                            onHorizontalDragStart: (d) =>
                                updateSelection(d.localPosition.dx),
                            onHorizontalDragUpdate: (d) =>
                                updateSelection(d.localPosition.dx),
                            onHorizontalDragEnd: (_) =>
                                setState(() => _selectedIndex = null),
                            child: SizedBox(
                              height: 200,
                              width: double.infinity,
                              child: CustomPaint(
                                painter: _ElevationChartPainter(
                                  samples: samples,
                                  minEle: minEle,
                                  maxEle: maxEle,
                                  lineColor: theme.colorScheme.primary,
                                  gridColor: theme.colorScheme.outlineVariant
                                      .withAlpha(110),
                                  labelColor:
                                      theme.colorScheme.onSurfaceVariant,
                                  selectedIndex: _selectedIndex,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ElevationChartPainter extends CustomPainter {
  final List<_ElevationSample> samples;
  final double minEle;
  final double maxEle;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  const _ElevationChartPainter({
    required this.samples,
    required this.minEle,
    required this.maxEle,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 44.0;
    const rightPad = 12.0;
    const topPad = 12.0;
    const bottomPad = 24.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0 || samples.length < 2) return;

    final rangeEle = (maxEle - minEle).abs() < 1.0 ? 20.0 : (maxEle - minEle);
    final yMin = minEle - rangeEle * 0.08;
    final yMax = maxEle + rangeEle * 0.08;
    final ySpan = yMax - yMin;

    final maxDist = samples.last.distanceKm <= 0 ? 1.0 : samples.last.distanceKm;

    Offset pointFor(int i) {
      final s = samples[i];
      final x = leftPad + (s.distanceKm / maxDist) * chartWidth;
      final y = topPad + (1.0 - (s.altitudeM - yMin) / ySpan) * chartHeight;
      return Offset(x, y);
    }

    // Línies horitzontals de graella + etiquetes d'altitud
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    const horizontalSteps = 3;
    for (int i = 0; i <= horizontalSteps; i++) {
      final t = i / horizontalSteps;
      final y = topPad + t * chartHeight;
      final eleVal = yMax - t * ySpan;

      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${eleVal.round()}m',
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    // Etiquetes d'eix X (distància en km)
    const xSteps = 3;
    for (int i = 0; i <= xSteps; i++) {
      final t = i / xSteps;
      final x = leftPad + t * chartWidth;
      final kmVal = t * maxDist;

      final tp = TextPainter(
        text: TextSpan(
          text: '${kmVal.toStringAsFixed(1)} km',
          style: TextStyle(color: labelColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x - tp.width / 2).clamp(leftPad, size.width - tp.width);
      tp.paint(canvas, Offset(dx, size.height - bottomPad + 6));
    }

    // Camí de la línia i àrea ombrejada
    final linePath = Path();
    final fillPath = Path();

    final firstPt = pointFor(0);
    linePath.moveTo(firstPt.dx, firstPt.dy);
    fillPath.moveTo(firstPt.dx, topPad + chartHeight);
    fillPath.lineTo(firstPt.dx, firstPt.dy);

    for (int i = 1; i < samples.length; i++) {
      final pt = pointFor(i);
      linePath.lineTo(pt.dx, pt.dy);
      fillPath.lineTo(pt.dx, pt.dy);
    }

    final lastPt = pointFor(samples.length - 1);
    fillPath.lineTo(lastPt.dx, topPad + chartHeight);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withAlpha(95),
          lineColor.withAlpha(10),
        ],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(linePath, strokePaint);

    // Cursor interactiu si l'usuari toca o arrossega
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < samples.length) {
      final pt = pointFor(selectedIndex!);
      final guidePaint = Paint()
        ..color = lineColor.withAlpha(140)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(pt.dx, topPad),
        Offset(pt.dx, topPad + chartHeight),
        guidePaint,
      );
      canvas.drawCircle(pt, 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 4.0, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _ElevationChartPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.samples != samples ||
        oldDelegate.lineColor != lineColor;
  }
}
