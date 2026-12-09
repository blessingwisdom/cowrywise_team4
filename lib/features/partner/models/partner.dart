/// The user's accountability partner.
class Partner {
  const Partner({
    required this.name,
    required this.goalTitle,
    this.partnershipId,
  });

  final String name;
  final String? partnershipId;
  final String goalTitle;

  String get initial => name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
}

class PartnerSummary {
  const PartnerSummary({
    required this.tasksDone,
    required this.tasksTotal,
    this.latestWin,
    this.sharedChallenge,
  });

  final int tasksDone;
  final int tasksTotal;
  final String? latestWin;
  final String? sharedChallenge;
}

/// An encouragement message from the partner.
class Cheer {
  const Cheer({required this.fromName, required this.message});

  final String fromName;
  final String message;
}
