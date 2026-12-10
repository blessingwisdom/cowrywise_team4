import 'package:cowrywise_team4/features/auth/auth_providers.dart';
import 'package:cowrywise_team4/features/check_in/models/check_in.dart';
import 'package:cowrywise_team4/features/goal/models/goal.dart';
import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/features/today/models/task.dart';
import 'package:cowrywise_team4/shared/data/api_accountability_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class AccountabilityRepository {
  Future<Goal?> fetchGoal();
  Future<List<Task>> buildPlan(Goal goal);

  Future<List<Task>> fetchWeeklyTasks();
  Future<void> setTaskDone(String taskId, {required bool done});

  Future<void> submitCheckIn(CheckIn checkIn);
  Future<List<Task>> planNextWeek();

  Future<Partner?> fetchPartner();
  Future<PartnerSummary> fetchPartnerSummary();
  Stream<Cheer?> watchLatestCheer();
  Future<void> sendEncouragement(String message);
  Future<List<PartnerInvite>> fetchInvites();
  Future<PartnerInvite> createInvite({String? goalId, int expiresInDays = 7});

  /// Accepts someone else's invite code. Throws if it's invalid or expired.
  Future<void> acceptInvite(String token);
}

final accountabilityRepositoryProvider = Provider<AccountabilityRepository>((
  ref,
) {
  // Rebuild when a different user signs in (or out), so every provider
  // that depends on the repository refetches instead of showing stale data.
  ref.watch(authControllerProvider.select((s) => s.value?.userId));
  return ApiAccountabilityRepository(ref.watch(apiClientProvider));
});
