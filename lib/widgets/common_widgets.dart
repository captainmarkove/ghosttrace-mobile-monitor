// Reusable StatelessWidgets. They only show the values given to them.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';

/// App mark used on the splash, login and register screens.
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
      ),
      child: Icon(
        Icons.shield_moon_outlined,
        color: AppColors.accent,
        size: size * 0.54,
      ),
    );
  }
}

/// Small upper-case label above a group of content.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
                color: AppColors.textMuted,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A bordered card with standard padding.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Tinted label such as "Critical" or "Healthy".
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class SeverityPill extends StatelessWidget {
  final Severity severity;
  const SeverityPill(this.severity, {super.key});

  @override
  Widget build(BuildContext context) =>
      Pill(severity.label, severityColor(severity));
}

class StatePill extends StatelessWidget {
  final HostState state;
  const StatePill(this.state, {super.key});

  @override
  Widget build(BuildContext context) => Pill(state.label, stateColor(state));
}

/// One headline number with a label, used in the overview grid.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final Color color;
  final IconData icon;
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
          ),
        ],
      ),
    );
  }
}

/// Thin horizontal bar for a 0 - 100 value.
class RiskBar extends StatelessWidget {
  final int value;
  final double height;
  const RiskBar(this.value, {super.key, this.height = 5});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: AppColors.border),
          FractionallySizedBox(
            widthFactor: (value / 100).clamp(0.02, 1.0),
            child: Container(height: height, color: riskColor(value)),
          ),
        ],
      ),
    );
  }
}

/// Circular gauge with the number in the middle.
class RiskRing extends StatelessWidget {
  final int value;
  final double size;
  final double stroke;
  const RiskRing(this.value, {super.key, this.size = 86, this.stroke = 7});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value / 100,
              strokeWidth: stroke,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.border,
              color: riskColor(value),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  fontSize: size * 0.32,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              Text(
                'RISK',
                style: TextStyle(
                  fontSize: size * 0.11,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small bar chart for the last risk samples of a host.
class MiniBars extends StatelessWidget {
  final List<int> values;
  final double height;
  const MiniBars(this.values, {super.key, this.height = 90});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++) ...[
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${values[i]}',
                    style: AppTheme.mono(
                      size: 10,
                      color: i == values.length - 1
                          ? AppColors.text
                          : AppColors.textFaint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: (height - 22) * (values[i] / 100).clamp(0.04, 1.0),
                    decoration: BoxDecoration(
                      color: riskColor(values[i])
                          .withValues(alpha: i == values.length - 1 ? 1 : 0.55),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
            if (i != values.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

/// Label on the left, value on the right.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;
  const InfoRow(this.label, this.value, {super.key, this.mono = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: mono
                  ? AppTheme.mono(size: 12.5)
                  : const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// List row for one alert.
class AlertTile extends StatelessWidget {
  final SecurityAlert alert;
  final VoidCallback onTap;
  const AlertTile({super.key, required this.alert, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = severityColor(alert.severity);
    final host = MonitorService.instance.hostById(alert.hostId);
    final dimmed = !alert.isOpen;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: dimmed ? AppColors.border : color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SeverityPill(alert.severity),
                          const SizedBox(width: 8),
                          Text(alert.id,
                              style: AppTheme.mono(
                                  size: 11.5, color: AppColors.textMuted)),
                          const Spacer(),
                          Text(timeAgo(alert.raisedAt),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textFaint)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        alert.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: dimmed ? AppColors.textMuted : AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.dns_outlined,
                              size: 14, color: AppColors.textFaint),
                          const SizedBox(width: 5),
                          Text(host.hostname,
                              style: AppTheme.mono(
                                  size: 12, color: AppColors.textMuted)),
                          const SizedBox(width: 10),
                          Text(alert.mitreId,
                              style: AppTheme.mono(
                                  size: 12, color: AppColors.textFaint)),
                          const Spacer(),
                          if (!alert.isOpen)
                            Text(alert.status.label,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// List row for one host.
class HostTile extends StatelessWidget {
  final MonitoredHost host;
  final VoidCallback onTap;
  const HostTile({super.key, required this.host, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: stateColor(host.state),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(host.hostname,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.mono(
                              size: 13.5, weight: FontWeight.w700)),
                    ),
                    if (host.pinned) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.push_pin,
                          size: 13, color: AppColors.accent),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${host.role}  ·  ${host.ip}',
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 9),
                RiskBar(host.risk),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 84,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${host.risk}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: riskColor(host.risk),
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                StatePill(host.state),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when a list has nothing to display.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textFaint),
            const SizedBox(height: 14),
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13.5, color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
