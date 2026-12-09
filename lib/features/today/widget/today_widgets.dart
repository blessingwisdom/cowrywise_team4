import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cowrywise_team4/app/theme.dart';
import 'package:cowrywise_team4/features/partner/partner_provider.dart';
import 'package:cowrywise_team4/features/today/models/task.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';

class NextStepCard extends StatelessWidget {
  const NextStepCard({super.key, required this.task, required this.onDone});

  final Task task;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your next step',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            task.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onDone,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class AllDoneCard extends StatelessWidget {
  const AllDoneCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Text(
        "You've finished everything this week. Nice work!",
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

class WeeklyProgressRow extends StatelessWidget {
  const WeeklyProgressRow({super.key, required this.progress});

  final WeeklyProgress progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: 'This week: ${progress.done} of ${progress.total} tasks done',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox.square(
            dimension: 76,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.fraction,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  color: AppColors.primary,
                  backgroundColor: AppColors.tint,
                ),
                Center(
                  child: Text(
                    '${progress.percent}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This week', style: textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${progress.done} of ${progress.total} tasks done',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, required this.onToggle});

  final Task task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: task.done,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Icon(
                  task.done ? Icons.circle : Icons.radio_button_unchecked,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      color: task.done ? AppColors.muted : AppColors.navy,
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CheerBanner extends ConsumerWidget {
  const CheerBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cheer = ref.watch(latestCheerProvider).value;
    if (cheer == null) return const SizedBox.shrink();

    return AppCard(
      child: Row(
        children: [
          InitialAvatar(initial: cheer.fromName.substring(0, 1)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${cheer.fromName} is cheering you on',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '"${cheer.message}"',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
