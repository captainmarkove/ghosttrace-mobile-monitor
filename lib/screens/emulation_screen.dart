// Results of the red-team (attack emulation) runs and which techniques the
// detection agents caught.

import 'package:flutter/material.dart';

import '../services/monitor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class EmulationScreen extends StatelessWidget {
  const EmulationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final runs = MonitorService.instance.emulationRuns;
    return Scaffold(
      appBar: AppBar(title: const Text('Attack emulation')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'Each run replays an attack chain on a test host. A technique counts as detected when GhostTrace raised an alert for it.',
            style: TextStyle(
                fontSize: 13, color: AppColors.textMuted, height: 1.45),
          ),
          const SizedBox(height: 16),
          for (final run in runs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(run.id,
                            style: AppTheme.mono(
                                size: 12, color: AppColors.textMuted)),
                        const Spacer(),
                        Text(run.finishedAgo,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textFaint)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(run.name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(run.profile,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textMuted)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                            '${run.detectedCount} of ${run.techniques.length} detected',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text('${(run.coverage * 100).round()}%',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: run.coverage >= 0.75
                                    ? AppColors.healthy
                                    : AppColors.medium)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: run.coverage,
                        minHeight: 5,
                        backgroundColor: AppColors.border,
                        color: run.coverage >= 0.75
                            ? AppColors.healthy
                            : AppColors.medium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final t in run.techniques)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              t.detected
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                              size: 17,
                              color: t.detected
                                  ? AppColors.healthy
                                  : AppColors.critical,
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 74,
                              child: Text(t.mitreId,
                                  style: AppTheme.mono(
                                      size: 11.5, color: AppColors.textMuted)),
                            ),
                            Expanded(
                              child: Text(t.name,
                                  style: const TextStyle(fontSize: 13)),
                            ),
                            if (t.detectedBy != null)
                              Text(t.detectedBy!,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textFaint)),
                            if (!t.detected)
                              const Text('Missed',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.critical,
                                      fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
