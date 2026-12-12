import 'dart:math' as math;

import 'package:dockrent_app/ui/views/dashboard/models/dashboard_models.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

String formatDashboardCurrency(String? raw) {
  if (raw == null || raw.isEmpty) return '₹0.00';
  final t = raw.trim();
  if (t.startsWith('-')) return '-₹${t.substring(1)}';
  return '₹$t';
}

class DashboardTrendChartCard extends StatelessWidget {
  final String title;
  final DashboardTrendChartModel chart;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  const DashboardTrendChartCard({
    super.key,
    required this.title,
    required this.chart,
    required this.isLoading,
    this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (chart.dateFrom.isNotEmpty)
                  Text(
                    '${chart.dateFrom} → ${chart.dateTo}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            if (chart.dateConvention.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                chart.dateConvention,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            if (isLoading)
              const SizedBox(
                height: 160,
                child: LoadingView(message: 'Loading chart...'),
              )
            else if (error != null)
              SizedBox(
                height: 160,
                child: ErrorStateView(message: error!, onRetry: onRetry),
              )
            else if (chart.series.isEmpty)
              const SizedBox(
                height: 160,
                child:
                    EmptyStateView(title: 'No trend data for selected range'),
              )
            else ...[
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _legendDot(context, cs.primary, 'Net'),
                  _legendDot(context, cs.secondaryContainer, 'Gross'),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DualBarPainter(
                    bars: chart.series
                        .map((p) => _BarPair(p.label, p.netValue, p.grossValue))
                        .toList(),
                    primaryColor: cs.primary,
                    secondaryColor: cs.secondaryContainer,
                    gridColor: cs.outlineVariant,
                    labelColor: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CashFlowChartCard extends StatelessWidget {
  final CashFlowChartModel chart;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  const CashFlowChartCard({
    super.key,
    required this.chart,
    required this.isLoading,
    this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Cash Flow (Receipts vs Payments)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (chart.dateFrom.isNotEmpty)
                  Text(
                    '${chart.dateFrom} → ${chart.dateTo}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            if (chart.basisNote.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                chart.basisNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            if (isLoading)
              const SizedBox(
                height: 160,
                child: LoadingView(message: 'Loading cash flow...'),
              )
            else if (error != null)
              SizedBox(
                height: 160,
                child: ErrorStateView(message: error!, onRetry: onRetry),
              )
            else if (chart.series.isEmpty)
              const SizedBox(
                height: 160,
                child: EmptyStateView(title: 'No cash flow data'),
              )
            else ...[
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _legendDot(context, cs.primary, 'Receipts'),
                  _legendDot(context, cs.error, 'Payments'),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DualBarPainter(
                    bars: chart.series
                        .map((p) => _BarPair(p.label, p.receipts, p.payments))
                        .toList(),
                    primaryColor: cs.primary,
                    secondaryColor: cs.error,
                    gridColor: cs.outlineVariant,
                    labelColor: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _legendDot(BuildContext context, Color color, String label) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class _BarPair {
  final String label;
  final double a;
  final double b;
  const _BarPair(this.label, this.a, this.b);
}

class _DualBarPainter extends CustomPainter {
  final List<_BarPair> bars;
  final Color primaryColor;
  final Color secondaryColor;
  final Color gridColor;
  final Color labelColor;

  _DualBarPainter({
    required this.bars,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 24) return;

    final chartHeight = size.height - 22;
    double maxVal = 1.0;
    for (final bar in bars) {
      maxVal = math.max(maxVal, math.max(bar.a.abs(), bar.b.abs()));
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, chartHeight),
      Offset(size.width, chartHeight),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, chartHeight * 0.5),
      Offset(size.width, chartHeight * 0.5),
      gridPaint..color = gridColor.withValues(alpha: 0.4),
    );

    final visibleBars =
        bars.length > 14 ? bars.sublist(bars.length - 14) : bars;
    final slotWidth = size.width / visibleBars.length;
    final barWidth = math.max(3.0, math.min(12.0, slotWidth * 0.28));

    final p1 = Paint()..color = primaryColor;
    final p2 = Paint()..color = secondaryColor;

    final labelStep = math.max(1, (visibleBars.length / 5).ceil());

    for (var i = 0; i < visibleBars.length; i++) {
      final item = visibleBars[i];
      final cx = (i * slotWidth) + (slotWidth / 2);

      final h1 = (item.a.clamp(0, maxVal) / maxVal) * (chartHeight - 6);
      final h2 = (item.b.clamp(0, maxVal) / maxVal) * (chartHeight - 6);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barWidth - 1, chartHeight - h1, barWidth, h1),
          const Radius.circular(3),
        ),
        p1,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1, chartHeight - h2, barWidth, h2),
          const Radius.circular(3),
        ),
        p2,
      );

      if (i % labelStep == 0 || i == visibleBars.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: item.label,
            style: TextStyle(color: labelColor, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: math.max(24, slotWidth * labelStep));
        tp.paint(
          canvas,
          Offset(
            (cx - tp.width / 2).clamp(0, math.max(0, size.width - tp.width)),
            chartHeight + 4,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DualBarPainter oldDelegate) =>
      oldDelegate.bars != bars ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
