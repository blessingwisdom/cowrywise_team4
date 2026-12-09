import 'package:collection/collection.dart';
import 'package:cowrywise_team4/features/goal/goal_provider.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/task.dart';

final weeklyTasksProvider =
    AsyncNotifierProvider<WeeklyTasksNotifier, List<Task>>(
      WeeklyTasksNotifier.new,
    );

class WeeklyTasksNotifier extends AsyncNotifier<List<Task>> {
  AccountabilityRepository get _repo =>
      ref.read(accountabilityRepositoryProvider);

  @override
  Future<List<Task>> build() async {
    final goal = await ref.watch(goalProvider.future);
    if (goal == null) return const [];
    return ref.watch(accountabilityRepositoryProvider).fetchWeeklyTasks();
  }

  Future<void> toggle(String taskId) async {
    final previous = state.value;
    final task = previous?.firstWhereOrNull((t) => t.id == taskId);
    if (previous == null || task == null) return;

    final done = !task.done;
    state = AsyncData([
      for (final t in previous) t.id == taskId ? t.copyWith(done: done) : t,
    ]);
    try {
      await _repo.setTaskDone(taskId, done: done);
    } catch (_) {
      if (ref.mounted) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> completeNextStep() async {
    final next = state.value?.firstWhereOrNull((t) => !t.done);
    if (next != null) await toggle(next.id);
  }

  Future<void> planNextWeek() async {
    final tasks = await _repo.planNextWeek();
    if (ref.mounted) state = AsyncData(tasks);
  }
}

final nextStepProvider = Provider<Task?>((ref) {
  final tasks = ref.watch(weeklyTasksProvider).value;
  return tasks?.firstWhereOrNull((t) => !t.done);
});

final weeklyProgressProvider = Provider<WeeklyProgress>((ref) {
  final tasks = ref.watch(weeklyTasksProvider).value ?? const <Task>[];
  return WeeklyProgress(
    done: tasks.where((t) => t.done).length,
    total: tasks.length,
  );
});
