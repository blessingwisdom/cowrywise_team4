import 'package:cowrywise_team4/app/router.dart';
import 'package:cowrywise_team4/app/theme.dart';
import 'package:cowrywise_team4/features/partner/invite_page.dart';
import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/features/partner/partner_provider.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// What you share with your partner, and the invites you've sent.
///
/// Sharing is set per invite (all goals, or one goal); the API has no
/// separate privacy settings, so this screen explains what's visible and
/// lists your invites rather than offering toggles that wouldn't save.
class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final invites = ref.watch(invitesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: PageBody(
        bottom: FilledButton(
          onPressed: () => context.push(AppRoutes.partnerInvite),
          child: const Text('Create a new invite'),
        ),
        children: [
          Text('What your partner can see', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Bullet(Icons.flag_outlined, 'Your goal and its deadline'),
          const _Bullet(
            Icons.check_circle_outline,
            'How many tasks you finished this week, and their names',
          ),
          const _Bullet(Icons.person_outline, 'Your name'),
          const SizedBox(height: 20),
          Text('What stays private', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          const _Bullet(
            Icons.lock_outline,
            'Your weekly check-ins (wins and blockers)',
          ),
          const _Bullet(Icons.lock_outline, 'Your email address'),
          const _Bullet(
            Icons.lock_outline,
            'Goals you didn\'t share, if you invited them to just one',
          ),
          const SizedBox(height: 24),
          Text('Your invites', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'What a partner sees is set when you create the invite. '
            'To share something different, create a new invite.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ...invites.when(
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (_, _) => [
              ErrorRetry(
                message: "Couldn't load your invites.",
                onRetry: () => ref.invalidate(invitesProvider),
              ),
            ],
            data: (list) => list.isEmpty
                ? [Text("You haven't invited anyone yet.")]
                : [
                    for (final invite in list) ...[
                      _InviteTile(invite),
                      const SizedBox(height: 8),
                    ],
                  ],
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _InviteTile extends StatelessWidget {
  const _InviteTile(this.invite);

  final PartnerInvite invite;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scope = invite.sharesAllGoals ? 'All active goals' : 'One goal';
    final status = invite.isAccepted
        ? 'Accepted'
        : invite.isExpired
        ? 'Expired'
        : 'Waiting · expires ${formatShortDate(invite.expiresAt)}';

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(scope, style: textTheme.titleSmall),
                Text(status, style: textTheme.bodySmall),
              ],
            ),
          ),
          if (invite.isOpen)
            IconButton(
              tooltip: 'Copy link',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: invite.inviteUrl));
                if (context.mounted) showSnack(context, 'Link copied');
              },
            ),
        ],
      ),
    );
  }
}
