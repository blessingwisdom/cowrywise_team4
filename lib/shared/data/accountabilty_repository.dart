import 'dart:async';

import 'package:cowrywise_team4/app/config.dart';
import 'package:cowrywise_team4/features/check_in/models/check_in.dart';
import 'package:cowrywise_team4/features/goal/models/goal.dart';
import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/features/today/models/task.dart';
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
}

/// THE SWITCH. `USE_FAKE_BACKEND=true` → in-memory demo data;
/// otherwise the Done API at [AppConfig.apiBaseUrl].
final accountabilityRepositoryProvider = Provider<AccountabilityRepository>((
  ref,
) {
  if (ref.watch(useFakeBackendProvider)) {
    final repo = InMemoryAccountabilityRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }

  // Rebuild when a different user signs in (or out), so every provider
  // that depends on the repository refetches instead of showing stale data.
  ref.watch(authControllerProvider.select((s) => s.value?.userId));
  return ApiAccountabilityRepository(ref.watch(apiClientProvider));
});

/// Fake backend seeded with the data from the Figma mockups.
class InMemoryAccountabilityRepository implements AccountabilityRepository {
  InMemoryAccountabilityRepository({
    this.latency = const Duration(milliseconds: 300),
  });

  /// Simulated network delay. Use [Duration.zero] in tests.
  final Duration latency;

  Goal? _goal = Goal(
    id: 'g1',
    title: 'Finish my certification course',
    deadline: DateTime.now().add(const Duration(days: 60)),
    hoursPerWeek: 6,
  );

  List<Task> _tasks = const [
    Task(id: 't1', title: 'Set up study schedule', done: true),
    Task(id: 't2', title: 'Finish Module 1 reading', done: true),
    Task(id: 't3', title: 'Take the Module 1 quiz', done: true),
    Task(id: 't4', title: 'Make flashcards for Module 1', done: true),
    Task(id: 't5', title: 'Watch Module 2 lectures', done: true),
    Task(id: 't6', title: 'Finish Module 2 reading'),
    Task(id: 't7', title: 'Practise 10 exam questions'),
    Task(id: 't8', title: 'Review weak topics'),
  ];

  final List<CheckIn> _checkIns = [];
  int _week = 1;
  int _nextId = 100;

  Cheer? _latestCheer = const Cheer(
    fromName: 'Lola',
    message: 'Great start this week!',
  );
  final _cheers = StreamController<Cheer?>.broadcast();

  Future<void> _delay() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);

  String _newId() => 't${_nextId++}';

  @override
  Future<Goal?> fetchGoal() async {
    await _delay();
    return _goal;
  }

  @override
  Future<List<Task>> buildPlan(Goal goal) async {
    await _delay();
    _goal = goal;
    _week = 1;
    // Roughly one task per hour of available time, between 3 and 8 a week.
    final count = goal.hoursPerWeek.clamp(3, 8);
    _tasks = [
      Task(id: _newId(), title: 'Break "${goal.title}" into milestones'),
      Task(id: _newId(), title: 'Block ${goal.hoursPerWeek}h in your calendar'),
      for (var i = 1; i <= count - 2; i++)
        Task(id: _newId(), title: 'Focus session $i'),
    ];
    return _tasks;
  }

  @override
  Future<List<Task>> fetchWeeklyTasks() async {
    await _delay();
    return _tasks;
  }

  @override
  Future<void> setTaskDone(String taskId, {required bool done}) async {
    await _delay();
    _tasks = [
      for (final t in _tasks) t.id == taskId ? t.copyWith(done: done) : t,
    ];
  }

  @override
  Future<void> submitCheckIn(CheckIn checkIn) async {
    await _delay();
    _checkIns.add(checkIn);
  }

  @override
  Future<List<Task>> planNextWeek() async {
    await _delay();
    _week++;
    final carriedOver = _tasks.where((t) => !t.done).toList();
    _tasks = [
      ...carriedOver,
      for (var i = 1; i <= 3; i++)
        Task(id: _newId(), title: 'Week $_week focus session $i'),
    ];
    return _tasks;
  }

  @override
  Future<Partner?> fetchPartner() async {
    await _delay();
    return const Partner(
      name: 'Lola',
      goalTitle: 'Finish certification',
      partnershipId: 'p1',
    );
  }

  @override
  Future<PartnerSummary> fetchPartnerSummary() async {
    await _delay();
    return const PartnerSummary(
      tasksDone: 4,
      tasksTotal: 6,
      latestWin: 'Finished first practice test',
      sharedChallenge: 'Finding time on weeknights',
    );
  }

  @override
  Stream<Cheer?> watchLatestCheer() async* {
    yield _latestCheer;
    yield* _cheers.stream;
  }

  @override
  Future<void> sendEncouragement(String message) async {
    await _delay();
  }

  /// Test/demo hook: simulate the partner sending a cheer.
  void receiveCheer(Cheer cheer) {
    _latestCheer = cheer;
    _cheers.add(cheer);
  }

  void dispose() => _cheers.close();
}
