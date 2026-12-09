class Goal {
  const Goal({
    required this.title,
    required this.deadline,
    required this.hoursPerWeek,
  });

  final String title;
  final DateTime deadline;
  final int hoursPerWeek;
}
