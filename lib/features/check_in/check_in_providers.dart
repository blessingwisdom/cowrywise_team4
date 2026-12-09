import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:cowrywise_team4/features/check_in/models/check_in.dart';
import 'package:cowrywise_team4/features/today/today_providers.dart';

class CheckInFormState {
  const CheckInFormState({
    this.win = '',
    this.blockers = const {},
    this.shareWithPartner = true,
    this.isSubmitting = false,
  });

  final String win;
  final Set<Blocker> blockers;
  final bool shareWithPartner;
  final bool isSubmitting;

  CheckInFormState copyWith({
    String? win,
    Set<Blocker>? blockers,
    bool? shareWithPartner,
    bool? isSubmitting,
  }) => CheckInFormState(
    win: win ?? this.win,
    blockers: blockers ?? this.blockers,
    shareWithPartner: shareWithPartner ?? this.shareWithPartner,
    isSubmitting: isSubmitting ?? this.isSubmitting,
  );
}

/// Draft state for the weekly check-in form.
final checkInFormProvider =
    NotifierProvider.autoDispose<CheckInFormNotifier, CheckInFormState>(
      CheckInFormNotifier.new,
    );

class CheckInFormNotifier extends Notifier<CheckInFormState> {
  @override
  CheckInFormState build() => const CheckInFormState();

  void setWin(String win) => state = state.copyWith(win: win);

  void toggleBlocker(Blocker blocker) {
    final blockers = {...state.blockers};
    if (!blockers.remove(blocker)) blockers.add(blocker);
    state = state.copyWith(blockers: blockers);
  }

  void setShareWithPartner(bool share) =>
      state = state.copyWith(shareWithPartner: share);

  /// Throws on failure so the page can show an error.
  Future<void> submit() async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true);
    try {
      await ref
          .read(accountabilityRepositoryProvider)
          .submitCheckIn(
            CheckIn(
              win: state.win.trim(),
              blockers: state.blockers,
              shareWithPartner: state.shareWithPartner,
            ),
          );
      await ref.read(weeklyTasksProvider.notifier).planNextWeek();
      if (ref.mounted) state = const CheckInFormState();
    } catch (_) {
      if (ref.mounted) state = state.copyWith(isSubmitting: false);
      rethrow;
    }
  }
}
