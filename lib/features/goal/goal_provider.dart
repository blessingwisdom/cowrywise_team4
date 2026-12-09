import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/accountability_repository.dart';

import 'package:cowrywise_team4/features/goal/models/goal.dart';

final goalProvider = AsyncNotifierProvider<GoalNotifier, Goal?>(
  GoalNotifier.new,
);

class GoalNotifier extends AsyncNotifier<Goal?> {
  @override
  Future<Goal?> build() =>
      ref.watch(accountabilityRepositoryProvider).fetchGoal();

  /// "Build my plan". Errors end up in `state` as [AsyncError].
  Future<void> buildPlan(Goal goal) async {
    final repo = ref.read(accountabilityRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repo.buildPlan(goal);
      return goal;
    });
  }
}
