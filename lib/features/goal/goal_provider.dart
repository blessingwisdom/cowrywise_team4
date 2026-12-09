import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:cowrywise_team4/features/goal/models/goal.dart';

final goalProvider = AsyncNotifierProvider<GoalNotifier, Goal?>(
  GoalNotifier.new,
);

class GoalNotifier extends AsyncNotifier<Goal?> {
  @override
  Future<Goal?> build() =>
      ref.watch(accountabilityRepositoryProvider).fetchGoal();

  Future<void> buildPlan(Goal goal) async {
    final repo = ref.read(accountabilityRepositoryProvider);
    final previous = state;
    state = const AsyncLoading();
    try {
      await repo.buildPlan(goal);
      if (ref.mounted) state = AsyncData(goal);
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }
}
