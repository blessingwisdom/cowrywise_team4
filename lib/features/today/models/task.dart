/// A single step in this week's plan.
class Task {
  const Task({required this.id, required this.title, this.done = false});

  final String id;
  final String title;
  final bool done;

  Task copyWith({String? title, bool? done}) =>
      Task(id: id, title: title ?? this.title, done: done ?? this.done);
}

/// How far through this week's plan the user is.
class WeeklyProgress {
  const WeeklyProgress({required this.done, required this.total});

  final int done;
  final int total;

  double get fraction => total == 0 ? 0 : done / total;
  int get percent => (fraction * 100).round();
}
