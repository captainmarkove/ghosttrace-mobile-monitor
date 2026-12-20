// Overview: headline numbers, hosts that need attention, pipeline health
// and a link to the attack-emulation results.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'emulation_screen.dart';
import 'host_detail_screen.dart';

class OverviewTab extends StatelessWidget {
  final VoidCallback onChanged;
  final void Function(int) onOpenTab;
  const OverviewTab(
      {super.key, required this.onChanged, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final s = MonitorService.instance;
    final status = s.overallStatus;
    final statusColor = status == 'Action needed'
        ? AppColors.critical
        : status == 'Watch'
            ? AppColors.medium
            : AppColors.healthy;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      children: [
        Panel(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              RiskRing(s.averageRisk, size: 92),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Environment status',
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text(status,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: statusColor)),
                    const SizedBox(height: 6),
                    Text(
                      '${s.hosts.length} hosts monitored by eBPF sensors. '
                      'Ring shows the average risk score.',
                      style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                          height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            StatTile(
              label: 'Open alerts',
              value: '${s.openAlertCount}',
              caption: '${s.criticalOpenCount} critical',
              color: AppColors.critical,
              icon: Icons.notifications_active_outlined,
            ),
            StatTile(
              label: 'Contained hosts',
              value: '${s.countHosts(HostState.contained)}',
              caption: 'Isolated from network',
              color: AppColors.contained,
              icon: Icons.lock_outline,
            ),
            StatTile(
              label: 'Suspicious hosts',
              value: '${s.countHosts(HostState.suspicious)}',
              caption: 'Risk 50 or higher',
              color: AppColors.medium,
              icon: Icons.warning_amber_rounded,
            ),
            StatTile(
              label: 'Awaiting approval',
              value: '${s.pendingApprovalCount}',
              caption: 'Response requests',
              color: AppColors.accent,
              icon: Icons.hourglass_bottom,
            ),
          ],
        ),
        const SizedBox(height: 22),
        SectionTitle(
          'Needs attention',
          trailing: GestureDetector(
            onTap: () => onOpenTab(2),
            child: const Text('All hosts',
                style: TextStyle(fontSize: 12.5, color: AppColors.accent)),
          ),
        ),
        for (final host in s.attentionHosts.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HostTile(
              host: host,
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => HostDetailScreen(hostId: host.id),
                ));
                onChanged();
              },
            ),
          ),
        const SizedBox(height: 14),
        const SectionTitle('Telemetry pipeline'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              for (var i = 0; i < s.pipeline.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: s.pipeline[i].healthy
                              ? AppColors.healthy
                              : AppColors.critical,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.pipeline[i].name,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600)),
                            Text(s.pipeline[i].detail,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textFaint)),
                          ],
                        ),
                      ),
                      Text(s.pipeline[i].value,
                          style: AppTheme.mono(
                              size: 11.5, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('Detection coverage'),
        Panel(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EmulationScreen()),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${(s.overallCoverage * 100).round()}%',
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'of emulated attack techniques were detected',
                      style:
                          TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textFaint),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: s.overallCoverage,
                  minHeight: 6,
                  backgroundColor: AppColors.border,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'From ${s.emulationRuns.length} red-team runs by the offensive emulation agent',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textFaint),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
