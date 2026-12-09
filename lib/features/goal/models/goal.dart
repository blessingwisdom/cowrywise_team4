class Goal {
  const Goal({
    this.id,
    required this.title,
    required this.deadline,
    required this.hoursPerWeek,
  });

  final String? id;
  final String title;
  final DateTime? deadline;
  final int hoursPerWeek;
}
