// Host list with search box, state filter and pinned-only switch.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'host_detail_screen.dart';

class HostsTab extends StatefulWidget {
  final AppUser user;
  final VoidCallback onChanged;
  const HostsTab({super.key, required this.user, required this.onChanged});

  @override
  State<HostsTab> createState() => _HostsTabState();
}

class _HostsTabState extends State<HostsTab> {
  final _searchController = TextEditingController();
  HostState? _state;
  bool _pinnedOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _open(MonitoredHost host) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HostDetailScreen(hostId: host.id),
    ));
    widget.onChanged();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hosts = MonitorService.instance.searchHosts(
      query: _searchController.text,
      state: _state,
      pinnedOnly: _pinnedOnly,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search hostname, IP or role',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _state == null,
                  onSelected: (_) => setState(() => _state = null),
                ),
              ),
              for (final s in HostState.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                        '${s.label} ${MonitorService.instance.countHosts(s)}'),
                    selected: _state == s,
                    onSelected: (_) => setState(() => _state = s),
                  ),
                ),
              FilterChip(
                label: const Text('Pinned'),
                avatar: const Icon(Icons.push_pin_outlined, size: 15),
                selected: _pinnedOnly,
                onSelected: (v) => setState(() => _pinnedOnly = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: hosts.isEmpty
              ? const EmptyState(
                  icon: Icons.search_off,
                  title: 'No hosts found',
                  message: 'Check the spelling or clear the filters.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  itemCount: hosts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) =>
                      HostTile(host: hosts[i], onTap: () => _open(hosts[i])),
                ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
              '${hosts.length} of ${MonitorService.instance.hosts.length} hosts',
              style: AppTheme.mono(size: 11, color: AppColors.textFaint)),
        ),
      ],
    );
  }
}
