// Main screen after login. Holds the bottom navigation, the live-sync timer
// and passes a "something changed" callback to every tab.

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import 'alerts_tab.dart';
import 'hosts_tab.dart';
import 'overview_tab.dart';
import 'profile_tab.dart';
import 'response_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = MonitorService.instance;
  int _index = 0;
  Timer? _timer;

  static const _titles = [
    'Overview',
    'Alerts',
    'Hosts',
    'Response',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _onTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick() {
    if (!_service.liveSync || !mounted) return;
    final message = _service.sync();
    setState(() {});
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: 'VIEW',
              onPressed: () => setState(() => _index = 1),
            ),
          ),
        );
    }
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser!;
    final open = _service.openAlertCount;
    final pending = _service.pendingApprovalCount;

    final tabs = <Widget>[
      OverviewTab(
          onChanged: _refresh, onOpenTab: (i) => setState(() => _index = i)),
      AlertsTab(user: user, onChanged: _refresh),
      HostsTab(user: user, onChanged: _refresh),
      ResponseTab(user: user, onChanged: _refresh),
      ProfileTab(user: user, onChanged: _refresh),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _service.liveSync
                          ? AppColors.healthy
                          : AppColors.textFaint,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _service.liveSync
                        ? 'Live ${clock(_service.lastSync)}'
                        : 'Paused',
                    style:
                        AppTheme.mono(size: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: open > 0,
              label: Text('$open'),
              child: const Icon(Icons.notifications_none),
            ),
            selectedIcon: Badge(
              isLabelVisible: open > 0,
              label: Text('$open'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dns_outlined),
            selectedIcon: Icon(Icons.dns),
            label: 'Hosts',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.verified_user_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.verified_user),
            ),
            label: 'Response',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
