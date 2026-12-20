// Detail of one alert with evidence and the triage actions
// (acknowledge, false positive, escalate).

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/dialogs.dart';
import 'host_detail_screen.dart';

class AlertDetailScreen extends StatefulWidget {
  final String alertId;
  final AppUser user;
  const AlertDetailScreen(
      {super.key, required this.alertId, required this.user});

  @override
  State<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends State<AlertDetailScreen> {
  final _service = MonitorService.instance;
  late SecurityAlert _alert;

  @override
  void initState() {
    super.initState();
    _alert = _service.alerts.firstWhere((a) => a.id == widget.alertId);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _acknowledge() async {
    final note = await textPromptDialog(
      context,
      title: 'Acknowledge alert',
      label: 'Analyst note',
      hint: 'What did you check?',
      confirmText: 'Acknowledge',
    );
    if (note == null) return;
    _service.acknowledgeAlert(_alert, note, widget.user);
    setState(() {});
    _toast('${_alert.id} acknowledged');
  }

  Future<void> _falsePositive() async {
    final ok = await confirmDialog(
      context,
      title: 'Mark as false positive?',
      message:
          'The alert will be closed and the detection will be tuned later. This is recorded in your activity log.',
      confirmText: 'Mark false positive',
    );
    if (!ok) return;
    _service.markFalsePositive(_alert, widget.user);
    setState(() {});
    _toast('${_alert.id} closed as false positive');
  }

  Future<void> _escalate() async {
    final host = _service.hostById(_alert.hostId);
    final ok = await confirmDialog(
      context,
      title: 'Escalate to Security Lead?',
      message:
          'This creates a request to isolate ${host.hostname}. The host stays online until the request is approved.',
      confirmText: 'Escalate',
      danger: true,
    );
    if (!ok) return;
    final request = _service.escalateAlert(_alert, widget.user);
    setState(() {});
    _toast('Request ${request.id} sent for approval');
  }

  @override
  Widget build(BuildContext context) {
    final host = _service.hostById(_alert.hostId);
    final color = severityColor(_alert.severity);
    final canAct = widget.user.canTriage && _alert.isOpen;

    return Scaffold(
      appBar: AppBar(
          title: Text(_alert.id,
              style: AppTheme.mono(size: 16, weight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              SeverityPill(_alert.severity),
              const SizedBox(width: 8),
              Pill(_alert.status.label,
                  _alert.isOpen ? AppColors.accent : AppColors.textMuted),
              const Spacer(),
              Text(timeAgo(_alert.raisedAt),
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textFaint)),
            ],
          ),
          const SizedBox(height: 14),
          Text(_alert.title,
              style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  letterSpacing: -0.3)),
          const SizedBox(height: 10),
          Text(_alert.description,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textMuted, height: 1.5)),
          const SizedBox(height: 18),
          Panel(
            child: Column(
              children: [
                InfoRow('Host', host.hostname, mono: true),
                const Divider(height: 1),
                InfoRow('Detected by', _alert.source.label),
                const Divider(height: 1),
                InfoRow('Technique', '${_alert.mitreId}  ${_alert.mitreName}',
                    mono: true),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 124,
                        child: Text('Confidence',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textMuted)),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _alert.confidence,
                            minHeight: 6,
                            backgroundColor: AppColors.border,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${(_alert.confidence * 100).round()}%',
                          style: AppTheme.mono(
                              size: 12.5, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Evidence'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF080B10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in _alert.evidence)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.label,
                            style: AppTheme.mono(
                                size: 10.5, color: AppColors.textFaint)),
                        Text(e.value, style: AppTheme.mono(size: 12.5)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_alert.note != null && _alert.note!.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionTitle('Analyst note'),
            Panel(
              child: Text(_alert.note!,
                  style: const TextStyle(fontSize: 14, height: 1.45)),
            ),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => HostDetailScreen(hostId: host.id),
            )),
            icon: const Icon(Icons.dns_outlined, size: 18),
            label: Text('Open ${host.hostname}'),
          ),
          const SizedBox(height: 22),
          if (!widget.user.canTriage)
            const Panel(
              child: Row(
                children: [
                  Icon(Icons.visibility_outlined,
                      size: 18, color: AppColors.textMuted),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Platform Engineers have read-only access to alerts.',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            )
          else if (_alert.isOpen) ...[
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: canAct ? _acknowledge : null,
                child: const Text('Acknowledge'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: canAct ? _falsePositive : null,
                      child: const Text('False positive'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.critical,
                          side: BorderSide(
                              color:
                                  AppColors.critical.withValues(alpha: 0.5))),
                      onPressed: canAct ? _escalate : null,
                      child: const Text('Escalate'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
