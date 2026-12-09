import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cowrywise_team4/features/goal/goal_provider.dart';
import 'package:cowrywise_team4/app/router.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';
import 'package:cowrywise_team4/features/auth/auth_providers.dart';
import 'package:cowrywise_team4/features/today/today_providers.dart';
import 'package:cowrywise_team4/features/today/widget/today_widgets.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  static String _greeting(DateTime now, String name) {
    final part = now.hour < 12
        ? 'morning'
        : now.hour < 17
        ? 'afternoon'
        : 'evening';
    return 'Good $part, $name';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(goalProvider);
    if (goal.hasValue && goal.value == null) return const _NoGoalYet();

    final tasks = ref.watch(weeklyTasksProvider);
    final notifier = ref.read(weeklyTasksProvider.notifier);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (_) {
        if (context.mounted) showSnack(context, "Couldn't save. Try again.");
      }
    }

    return tasks.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => ErrorRetry(
        message: "Couldn't load this week's plan.",
        onRetry: () => ref.invalidate(weeklyTasksProvider),
      ),
      data: (allTasks) {
        final next = ref.watch(nextStepProvider);
        final progress = ref.watch(weeklyProgressProvider);
        final name = ref.watch(currentUserNameProvider);

        return PageBody(
          bottom: const CheerBanner(),
          children: [
            Text(
              _greeting(DateTime.now(), name),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (next != null)
              NextStepCard(
                task: next,
                onDone: () => run(notifier.completeNextStep),
              )
            else
              const AllDoneCard(),
            const SizedBox(height: 20),
            WeeklyProgressRow(progress: progress),
            const SizedBox(height: 16),
            for (final task in allTasks)
              if (task.id != next?.id)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TaskTile(
                    key: ValueKey(task.id),
                    task: task,
                    onToggle: () => run(() => notifier.toggle(task.id)),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _NoGoalYet extends StatelessWidget {
  const _NoGoalYet();

  @override
  Widget build(BuildContext context) {
    return PageBody(
      bottom: FilledButton(
        onPressed: () => context.go(AppRoutes.goal),
        child: const Text('Set a goal'),
      ),
      children: [
        Text('No plan yet', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Set a goal and we will build your first week.'),
      ],
    );
  }
}
