// Alerts list with severity filter chips and an "open only" switch.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'alert_detail_screen.dart';

class AlertsTab extends StatefulWidget {
  final AppUser user;
  final VoidCallback onChanged;
  const AlertsTab({super.key, required this.user, required this.onChanged});

  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends State<AlertsTab> {
  Severity? _severity;
  bool _openOnly = false;

  Future<void> _open(SecurityAlert alert) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AlertDetailScreen(alertId: alert.id, user: widget.user),
    ));
    widget.onChanged();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final alerts = MonitorService.instance
        .filterAlerts(severity: _severity, openOnly: _openOnly);

    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _severity == null,
                  onSelected: (_) => setState(() => _severity = null),
                ),
              ),
              for (final s in Severity.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.label),
                    selected: _severity == s,
                    onSelected: (_) => setState(() => _severity = s),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: Row(
            children: [
              Text('${alerts.length} alerts',
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textMuted)),
              const Spacer(),
              const Text('Open only',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
              Switch(
                value: _openOnly,
                onChanged: (v) => setState(() => _openOnly = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: alerts.isEmpty
              ? const EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'No alerts match',
                  message: 'Try another severity or turn off the filter.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: alerts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => AlertTile(
                    alert: alerts[i],
                    onTap: () => _open(alerts[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
