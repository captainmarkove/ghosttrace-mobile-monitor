// Dialogs and bottom sheets shared by several screens.

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/monitor_service.dart';
import '../theme/app_theme.dart';

/// Yes / No confirmation. Returns true when the user confirms.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message,
          style: const TextStyle(color: AppColors.textMuted, height: 1.45)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.critical)
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for a short text (analyst note, rejection reason).
/// Returns the text, or null when cancelled.
Future<String?> textPromptDialog(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmText,
  String hint = '',
}) {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          validator: (v) => AuthService.validateText(v, label: label),
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.of(context).pop(controller.text.trim());
            }
          },
          child: Text(confirmText),
        ),
      ],
    ),
  );
}

/// Bottom sheet to request a response action. When [host] is null the user
/// picks the host from a dropdown. Returns the new request, or null.
Future<ApprovalRequest?> showRequestSheet(
  BuildContext context, {
  MonitoredHost? host,
  required AppUser user,
}) {
  return showModalBottomSheet<ApprovalRequest>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    builder: (context) => Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _RequestForm(host: host, user: user),
    ),
  );
}

class _RequestForm extends StatefulWidget {
  final MonitoredHost? host;
  final AppUser user;
  const _RequestForm({required this.host, required this.user});

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  late MonitoredHost _host;
  ResponseType _type = ResponseType.isolateHost;

  @override
  void initState() {
    super.initState();
    _host = widget.host ?? MonitorService.instance.searchHosts().first;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final request = MonitorService.instance.requestResponse(
      host: _host,
      type: _type,
      reason: _reasonController.text,
      user: widget.user,
    );
    Navigator.of(context).pop(request);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Request response action',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text(
              'The request goes to the Security Lead for approval.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 18),
            if (widget.host == null) ...[
              DropdownButtonFormField<MonitoredHost>(
                initialValue: _host,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Host'),
                items: [
                  for (final h in MonitorService.instance.searchHosts())
                    DropdownMenuItem(
                      value: h,
                      child: Text(h.hostname, style: AppTheme.mono(size: 13)),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _host = v);
                },
              ),
              const SizedBox(height: 14),
            ] else ...[
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Host'),
                child: Text(_host.hostname, style: AppTheme.mono(size: 13)),
              ),
              const SizedBox(height: 14),
            ],
            DropdownButtonFormField<ResponseType>(
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Action'),
              items: [
                for (final t in ResponseType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _reasonController,
              maxLines: 3,
              validator: (v) =>
                  AuthService.validateText(v, min: 10, label: 'Reason'),
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Why is this action needed?',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _submit,
                child: const Text('Submit request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
