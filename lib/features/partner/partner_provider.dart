import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final partnerProvider = FutureProvider<Partner?>(
  (ref) => ref.watch(accountabilityRepositoryProvider).fetchPartner(),
);

final partnerSummaryProvider = FutureProvider<PartnerSummary>(
  (ref) => ref.watch(accountabilityRepositoryProvider).fetchPartnerSummary(),
);

/// Shown on the Today screen ("Lola is cheering you on").
final latestCheerProvider = StreamProvider<Cheer?>(
  (ref) => ref.watch(accountabilityRepositoryProvider).watchLatestCheer(),
);
final invitesProvider = FutureProvider.autoDispose<List<PartnerInvite>>(
  (ref) => ref.watch(accountabilityRepositoryProvider).fetchInvites(),
);
