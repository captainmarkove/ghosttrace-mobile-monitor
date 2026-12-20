// Profile: account details, permissions of the role, live-sync switch,
// activity log and sign out.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/dialogs.dart';

class ProfileTab extends StatefulWidget {
  final AppUser user;
  final VoidCallback onChanged;
  const ProfileTab({super.key, required this.user, required this.onChanged});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _service = MonitorService.instance;

  Future<void> _signOut() async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will return to the login screen.',
      confirmText: 'Sign out',
    );
    if (!ok || !mounted) return;
    AuthService.instance.signOut();
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  Widget _permission(String text, bool allowed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(allowed ? Icons.check : Icons.close,
              size: 17,
              color: allowed ? AppColors.healthy : AppColors.textFaint),
          const SizedBox(width: 10),
          Text(text,
              style: TextStyle(
                  fontSize: 13.5,
                  color: allowed ? AppColors.text : AppColors.textFaint)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final log = _service.activity;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Panel(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.accent.withValues(alpha: 0.16),
                child: Text(user.initials,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(user.email,
                        style: AppTheme.mono(
                            size: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 8),
                    Pill(user.role.label, AppColors.accent),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionTitle('What this role can do'),
        Panel(
          child: Column(
            children: [
              _permission('View alerts, hosts and coverage', true),
              _permission('Acknowledge and escalate alerts', user.canTriage),
              _permission('Request response actions', user.canTriage),
              _permission('Approve or reject requests', user.canDecide),
              _permission('Release isolated hosts', user.canDecide),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionTitle('Settings'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Live sync',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
            subtitle: const Text('Refresh the pipeline every 8 seconds',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            value: _service.liveSync,
            onChanged: (v) {
              setState(() => _service.liveSync = v);
              widget.onChanged();
            },
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle('Activity log',
            trailing: Text('${log.length} entries',
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textFaint))),
        Panel(
          child: log.isEmpty
              ? const Text('No actions yet.',
                  style: TextStyle(color: AppColors.textMuted))
              : Column(
                  children: [
                    for (final entry in log.take(8))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Text(clock(entry.time),
                                style: AppTheme.mono(
                                    size: 11.5, color: AppColors.textFaint)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(entry.action,
                                  style: const TextStyle(fontSize: 13.5)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sign out'),
          ),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text('GhostTrace Mobile Monitor · v1.0.0',
              style: TextStyle(fontSize: 11.5, color: AppColors.textFaint)),
        ),
      ],
    );
  }
}
