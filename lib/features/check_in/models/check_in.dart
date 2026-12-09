/// Reasons a week didn't go to plan (the chips on the check-in screen).
enum Blocker {
  tooBusy('Too busy'),
  lostMotivation('Lost motivation'),
  taskTooBig('Task too big'),
  lifeHappened('Life happened'),
  other('Other');

  const Blocker(this.label);
  final String label;
}

/// A submitted weekly check-in.
class CheckIn {
  const CheckIn({
    required this.win,
    required this.blockers,
    required this.shareWithPartner,
  });

  final String win;
  final Set<Blocker> blockers;
  final bool shareWithPartner;
}
