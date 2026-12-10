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

class PartnerInvite {
  const PartnerInvite({
    required this.id,
    required this.token,
    required this.inviteUrl,
    required this.status,
    required this.expiresAt,
    required this.sharesAllGoals,
    this.acceptedAt,
  });

  final String id;

  /// The code a partner types (or the `token=` in [inviteUrl]).
  final String token;
  final String inviteUrl;

  /// Server status, e.g. `pending` or `accepted`.
  final String status;
  final DateTime expiresAt;

  /// True: partner sees all active goals. False: one goal only.
  final bool sharesAllGoals;
  final DateTime? acceptedAt;

  bool get isAccepted => acceptedAt != null || status == 'accepted';
  bool get isExpired => !isAccepted && DateTime.now().isAfter(expiresAt);

  /// Still usable by a partner.
  bool get isOpen => !isAccepted && !isExpired;
}

/// Accepts a bare invite code or a full invite link
/// (`https://…/partners/accept?token=abc123`) and returns the code.
String inviteTokenFrom(String input) {
  final text = input.trim();
  final uri = Uri.tryParse(text);
  final fromQuery = uri?.queryParameters['token'];
  if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
  return text;
}

/// An encouragement message from the partner.
class Cheer {
  const Cheer({required this.fromName, required this.message});

  final String fromName;
  final String message;
}
