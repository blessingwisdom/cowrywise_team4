import 'dart:async';

import 'package:cowrywise_team4/features/check_in/models/check_in.dart';
import 'package:cowrywise_team4/features/goal/models/goal.dart';
import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/features/today/models/task.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:cowrywise_team4/shared/data/api_client.dart';

typedef _Json = Map<String, dynamic>;

/// [AccountabilityRepository] backed by the Done API (`/api/v1`).
///
/// Gaps between the design and the API (as of the current OpenAPI spec):
/// * "Share with my accountability partner" has no field on reflections,
///   so [CheckIn.shareWithPartner] is not sent.
/// * Partners' blockers aren't exposed, so [PartnerSummary.sharedChallenge]
///   is always null and that card is hidden.
/// * Nudges carry only `sender_id`; the name is looked up from shared goals.
class ApiAccountabilityRepository implements AccountabilityRepository {
  ApiAccountabilityRepository(
    this._api, {
    this.cheerPollInterval = const Duration(seconds: 60),
  });
  final ApiClient _api;

  /// How often to check for new nudges (the API has no push/stream).
  final Duration cheerPollInterval;

  String? _activeGoalId;

  // ---------------------------------------------------------------- goals

  @override
  Future<Goal?> fetchGoal() async {
    final goals = _list(await _api.get('/goals', query: {'status': 'active'}));
    if (goals.isEmpty) {
      _activeGoalId = null;
      return null;
    }
    // The app shows one goal: the most recently created active one.
    goals.sort(
      (a, b) =>
          (b['created_at'] as String).compareTo(a['created_at'] as String),
    );
    final goal = _goalFromJson(goals.first);
    _activeGoalId = goal.id;
    return goal;
  }

  @override
  Future<List<Task>> buildPlan(Goal goal) async {
    final previousId = _activeGoalId ?? (await fetchGoal())?.id;

    final created = await _api.post(
      '/goals',
      body: {
        'title': goal.title,
        if (goal.deadline != null) 'target_date': _date(goal.deadline!),
        'weekly_time_budget_minutes': (goal.hoursPerWeek * 60).clamp(30, 4200),
        'auto_breakdown': true, // server generates milestones + weekly tasks
      },
    ) as _Json;
    _activeGoalId = created['id'] as String;

    // Archive (not delete) the old goal so history is kept and only the new
    // plan is active. Done after creating so a failure never loses the goal.
    if (previousId != null && previousId != _activeGoalId) {
      try {
        await _api.patch('/goals/$previousId', body: {'status': 'archived'});
      } on ApiException {
        // Non-fatal: fetchGoal() picks the newest active goal anyway.
      }
    }
    return fetchWeeklyTasks();
  }

  // ---------------------------------------------------------------- tasks

  @override
  Future<List<Task>> fetchWeeklyTasks() async {
    final dashboard = await _api.get('/dashboard') as _Json;
    return [
      for (final t in _list(dashboard['this_week_tasks']))
        if (t['status'] != 'skipped') _taskFromJson(t),
    ];
  }

  @override
  Future<void> setTaskDone(String taskId, {required bool done}) async {
    await _api.patch(
      '/tasks/$taskId',
      body: {'status': done ? 'completed' : 'pending'},
    );
  }

  // -------------------------------------------------------------- check-in
  @override
  Future<void> submitCheckIn(CheckIn checkIn) async {
    await _api.post(
      '/reflections',
      body: {
        'wins': checkIn.win, // API requires 1–2000 chars
        'blockers': checkIn.blockers.isEmpty
            ? 'Nothing got in the way'
            : checkIn.blockers.map((b) => b.label).join(', '),
        if (_activeGoalId != null) 'goal_id': _activeGoalId,
        'reschedule_incomplete_to_next_week': true,
      },
    );
  }

  @override
  Future<List<Task>> planNextWeek() {
    // The reflection above already carried unfinished tasks over on the server; just reload what's scheduled now.
    return fetchWeeklyTasks();
  }

  // --------------------------------------------------------------- partner
  Future<List<_Json>> _sharedGoals() async =>
      _list(await _api.get('/partners/shared-goals'));

  @override
  Future<Partner?> fetchPartner() async {
    final shared = await _sharedGoals();
    if (shared.isEmpty) return null;
    final g = shared.first;
    return Partner(
      name: g['owner_name'] as String,
      goalTitle: g['goal_title'] as String,
      partnershipId: g['partnership_id'] as String,
    );
  }

  @override
  Future<PartnerSummary> fetchPartnerSummary() async {
    final shared = await _sharedGoals();
    if (shared.isEmpty) {
      return const PartnerSummary(tasksDone: 0, tasksTotal: 0);
    }
    final g = shared.first;
    final recent = (g['recent_completed_tasks'] as List?)?.cast<String>();
    return PartnerSummary(
      tasksDone: (g['completed_tasks'] as num).toInt(),
      tasksTotal: (g['total_tasks'] as num).toInt(),
      latestWin: (recent == null || recent.isEmpty) ? null : recent.first,
    );
  }

  @override
  Stream<Cheer?> watchLatestCheer() async* {
    while (true) {
      try {
        yield await _latestCheer();
      } on ApiException {
        // Keep polling; a transient failure shouldn't kill the banner.
      }
      await Future<void>.delayed(cheerPollInterval);
    }
  }

  Future<Cheer?> _latestCheer() async {
    final nudges = _list(
      await _api.get('/partners/nudges', query: {'unread_only': 'true'}),
    );
    if (nudges.isEmpty) return null;
    nudges.sort(
      (a, b) =>
          (b['created_at'] as String).compareTo(a['created_at'] as String),
    );
    final latest = nudges.first;

    final sender = (await _sharedGoals()).where(
      (g) => g['owner_id'] == latest['sender_id'],
    );
    return Cheer(
      fromName: sender.isEmpty
          ? 'Your partner'
          : sender.first['owner_name'] as String,
      message: latest['message'] as String,
    );
  }

  @override
  Future<void> sendEncouragement(String message) async {
    final shared = await _sharedGoals();
    if (shared.isEmpty) {
      throw const ApiException(null, 'You have no accountability partner yet.');
    }
    final g = shared.first;
    await _api.post(
      '/partners/nudges',
      body: {
        'partnership_id': g['partnership_id'],
        'goal_id': g['goal_id'],
        'message': message, // API allows up to 280 chars
      },
    );
  }

  ///------------invites
  @override
  Future<List<PartnerInvite>> fetchInvites() async {
    final invites = _list(await _api.get('/partners/invites'))
        .map(_inviteFromJson)
        .toList();
    invites.sort((a, b) => b.expiresAt.compareTo(a.expiresAt));
    return invites;
  }

  @override
  Future<PartnerInvite> createInvite({
    String? goalId,
    int expiresInDays = 7, // API allows 1–30
  }) async {
    final json = await _api.post(
      '/partners/invite',
      body: {'goal_id': ?goalId, 'expires_in_days': expiresInDays},
    );
    return _inviteFromJson(json as _Json);
  }

  @override
  Future<void> acceptInvite(String token) async {
    await _api.post('/partners/accept', body: {'token': token});
  }

  ///-----------mapping
  static PartnerInvite _inviteFromJson(_Json j) => PartnerInvite(
    id: j['id'] as String,
    token: j['token'] as String,
    inviteUrl: j['invite_url'] as String,
    status: j['status'] as String,
    expiresAt: DateTime.parse(j['expires_at'] as String),
    sharesAllGoals: j['goal_id'] == null,
    acceptedAt: j['accepted_at'] == null
        ? null
        : DateTime.parse(j['accepted_at'] as String),
  );

  static List<_Json> _list(Object? json) =>
      (json as List? ?? const []).cast<_Json>().toList();

  static Goal _goalFromJson(_Json j) {
    final minutes = (j['weekly_time_budget_minutes'] as num?)?.toInt() ?? 300;
    final target = j['target_date'] as String?;
    return Goal(
      id: j['id'] as String,
      title: j['title'] as String,
      deadline: target == null ? null : DateTime.tryParse(target),
      hoursPerWeek: (minutes / 60).round().clamp(1, 70),
    );
  }

  static Task _taskFromJson(_Json j) => Task(
    id: j['id'] as String,
    title: j['title'] as String,
    done: j['status'] == 'completed',
  );

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
