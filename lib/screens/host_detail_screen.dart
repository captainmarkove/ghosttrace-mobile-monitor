// Detail of one host: risk trend, facts, related alerts and actions.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/dialogs.dart';
import 'alert_detail_screen.dart';

class HostDetailScreen extends StatefulWidget {
  final String hostId;
  const HostDetailScreen({super.key, required this.hostId});

  @override
  State<HostDetailScreen> createState() => _HostDetailScreenState();
}

class _HostDetailScreenState extends State<HostDetailScreen> {
  final _service = MonitorService.instance;
  final AppUser _user = AuthService.instance.currentUser!;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _requestAction(MonitoredHost host) async {
    final request = await showRequestSheet(context, host: host, user: _user);
    if (request == null || !mounted) return;
    setState(() {});
    _toast('Request ${request.id} sent for approval');
  }

  Future<void> _release(MonitoredHost host) async {
    final ok = await confirmDialog(
      context,
      title: 'Release ${host.hostname}?',
      message:
          'Network isolation will be lifted and the host reconnects to the cluster.',
      confirmText: 'Release host',
    );
    if (!ok) return;
    _service.releaseHost(host, _user);
    setState(() {});
    _toast('${host.hostname} released');
  }

  @override
  Widget build(BuildContext context) {
    final host = _service.hostById(widget.hostId);
    final alerts = _service.alertsForHost(host.id);
    final pendingForHost = _service.approvals
        .where((r) => r.hostId == host.id && r.isPending)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(host.hostname,
            style: AppTheme.mono(size: 16, weight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: host.pinned ? 'Unpin host' : 'Pin host',
            icon: Icon(host.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                color: host.pinned ? AppColors.accent : null),
            onPressed: () {
              _service.togglePin(host, _user);
              setState(() {});
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Panel(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                RiskRing(host.risk, size: 84),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatePill(host.state),
                      const SizedBox(height: 10),
                      Text(host.role,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(host.ip,
                          style: AppTheme.mono(
                              size: 12.5, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Risk score, last 8 samples'),
          Panel(child: MiniBars(host.riskHistory)),
          const SizedBox(height: 18),
          const SectionTitle('Details'),
          Panel(
            child: Column(
              children: [
                InfoRow('Operating system', host.os),
                const Divider(height: 1),
                InfoRow('Sensor', 'eBPF agent, Falco rules'),
                const Divider(height: 1),
                InfoRow('Alerts', '${alerts.length} total'),
                const Divider(height: 1),
                InfoRow('Pending requests', '$pendingForHost'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle('Alerts on this host'),
          if (alerts.isEmpty)
            const Panel(
              child: Text('No alerts recorded for this host.',
                  style: TextStyle(fontSize: 13.5, color: AppColors.textMuted)),
            )
          else
            for (final alert in alerts)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AlertTile(
                  alert: alert,
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          AlertDetailScreen(alertId: alert.id, user: _user),
                    ));
                    if (mounted) setState(() {});
                  },
                ),
              ),
          const SizedBox(height: 14),
          if (!_user.canTriage)
            const Panel(
              child: Text(
                'Platform Engineers cannot request response actions.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            )
          else ...[
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () => _requestAction(host),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Request response action'),
              ),
            ),
            if (host.isolated && _user.canDecide) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _release(host),
                  icon: const Icon(Icons.lock_open, size: 18),
                  label: const Text('Release isolation'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
