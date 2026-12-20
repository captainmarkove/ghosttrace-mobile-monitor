// Approval queue. Everyone can see requests, only the Security Lead can
// approve or reject them.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/dialogs.dart';

class ResponseTab extends StatefulWidget {
  final AppUser user;
  final VoidCallback onChanged;
  const ResponseTab({super.key, required this.user, required this.onChanged});

  @override
  State<ResponseTab> createState() => _ResponseTabState();
}

class _ResponseTabState extends State<ResponseTab> {
  final _service = MonitorService.instance;
  bool _showPending = true;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approve(ApprovalRequest request) async {
    final host = _service.hostById(request.hostId);
    final ok = await confirmDialog(
      context,
      title: 'Approve ${request.id}?',
      message: '${request.type.label} will be executed on ${host.hostname}.',
      confirmText: 'Approve',
      danger: request.type == ResponseType.isolateHost,
    );
    if (!ok) return;
    _service.approve(request, widget.user);
    setState(() {});
    widget.onChanged();
    _toast('${request.id} approved');
  }

  Future<void> _reject(ApprovalRequest request) async {
    final reason = await textPromptDialog(
      context,
      title: 'Reject ${request.id}',
      label: 'Reason',
      hint: 'Why is this request rejected?',
      confirmText: 'Reject',
    );
    if (reason == null) return;
    _service.reject(request, widget.user, reason);
    setState(() {});
    widget.onChanged();
    _toast('${request.id} rejected');
  }

  Future<void> _newRequest() async {
    final request = await showRequestSheet(context, user: widget.user);
    if (request == null || !mounted) return;
    setState(() {});
    widget.onChanged();
    _toast('Request ${request.id} sent for approval');
  }

  @override
  Widget build(BuildContext context) {
    final all = _service.approvals;
    final list = all.where((r) => r.isPending == _showPending).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.user.canTriage
          ? FloatingActionButton.extended(
              onPressed: _newRequest,
              icon: const Icon(Icons.add),
              label: const Text('New request'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: true,
                      label: Text('Pending ${_service.pendingApprovalCount}')),
                  ButtonSegment(
                      value: false,
                      label: Text(
                          'Decided ${all.length - _service.pendingApprovalCount}')),
                ],
                selected: {_showPending},
                onSelectionChanged: (s) =>
                    setState(() => _showPending = s.first),
              ),
            ),
          ),
          if (_showPending && !widget.user.canDecide)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Panel(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 18, color: AppColors.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Only the Security Lead can approve or reject. You are signed in as ${widget.user.role.label}.',
                        style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                            height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.inbox_outlined,
                    title:
                        _showPending ? 'Nothing waiting' : 'No decisions yet',
                    message: _showPending
                        ? 'New response requests will appear here.'
                        : 'Approved and rejected requests are listed here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _RequestCard(
                      request: list[i],
                      canDecide: widget.user.canDecide,
                      onApprove: () => _approve(list[i]),
                      onReject: () => _reject(list[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final ApprovalRequest request;
  final bool canDecide;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  const _RequestCard({
    required this.request,
    required this.canDecide,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final host = MonitorService.instance.hostById(request.hostId);
    final statusColor = switch (request.status) {
      ApprovalStatus.pending => AppColors.accent,
      ApprovalStatus.approved => AppColors.healthy,
      ApprovalStatus.rejected => AppColors.critical,
    };

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(request.id,
                  style: AppTheme.mono(size: 12, color: AppColors.textMuted)),
              const SizedBox(width: 8),
              Pill(request.status.label, statusColor),
              const Spacer(),
              Text(timeAgo(request.requestedAt),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textFaint)),
            ],
          ),
          const SizedBox(height: 10),
          Text(request.type.label,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(host.hostname,
              style: AppTheme.mono(size: 12.5, color: AppColors.accent)),
          const SizedBox(height: 10),
          Text(request.reason,
              style: const TextStyle(
                  fontSize: 13.5, color: AppColors.textMuted, height: 1.45)),
          const SizedBox(height: 10),
          Text('Requested by ${request.requestedBy}',
              style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
          if (!request.isPending) ...[
            const Divider(height: 22),
            Text(
              '${request.status.label} by ${request.decidedBy}'
              '${request.decidedAt == null ? '' : ' · ${clock(request.decidedAt!)}'}',
              style:
                  const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(request.decisionNote ?? '',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textMuted, height: 1.4)),
          ],
          if (request.isPending && canDecide) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onApprove,
                    child: const Text('Approve'),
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
