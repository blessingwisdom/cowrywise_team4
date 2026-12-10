import 'package:cowrywise_team4/features/goal/goal_provider.dart';
import 'package:cowrywise_team4/features/partner/models/partner.dart';
import 'package:cowrywise_team4/features/partner/partner_provider.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Create an invite: pick what to share and for how long, then copy the
/// link or code and send it to your partner however you like.
class InvitePage extends ConsumerStatefulWidget {
  const InvitePage({super.key});

  @override
  ConsumerState<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends ConsumerState<InvitePage> {
  bool _shareAll = true;
  int _days = 7;
  bool _busy = false;
  PartnerInvite? _created;

  Future<void> _create(String? goalId) async {
    setState(() => _busy = true);
    try {
      final invite = await ref
          .read(accountabilityRepositoryProvider)
          .createInvite(
            goalId: _shareAll ? null : goalId,
            expiresInDays: _days,
          );
      ref.invalidate(invitesProvider);
      if (!mounted) return;
      setState(() => _created = invite);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, errorMessage(e, "Couldn't create the invite."));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final created = _created;
    return Scaffold(
      appBar: AppBar(title: const Text('Invite a partner')),
      body: created == null ? _buildForm(context) : _InviteReady(created),
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final goal = ref.watch(goalProvider).value;
    final goalId = goal?.id;

    return PageBody(
      bottom: FilledButton(
        onPressed: _busy ? null : () => _create(goalId),
        child: _busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Create invite link'),
      ),
      children: [
        Text(
          'Your partner sees your progress and can send you encouragement.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        Text('What to share', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        RadioGroup<bool>(
          groupValue: _shareAll,
          onChanged: (v) => setState(() => _shareAll = v ?? true),
          child: Column(
            children: [
              const RadioListTile<bool>(
                value: true,
                contentPadding: EdgeInsets.zero,
                title: Text('All my active goals'),
              ),
              RadioListTile<bool>(
                value: false,
                enabled: goalId != null,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  goal == null ? 'Just one goal' : 'Only "${goal.title}"',
                ),
                subtitle: goalId == null
                    ? const Text('Set a goal first to share just one.')
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Link expires after', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final days in const [1, 7, 30])
              ChoiceChip(
                label: Text(days == 1 ? '1 day' : '$days days'),
                selected: _days == days,
                onSelected: (_) => setState(() => _days = days),
              ),
          ],
        ),
      ],
    );
  }
}

/// Shown once the invite exists: the code, the link, and copy buttons.
class _InviteReady extends StatelessWidget {
  const _InviteReady(this.invite);

  final PartnerInvite invite;

  Future<void> _copy(BuildContext context, String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showSnack(context, '$what copied');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PageBody(
      bottom: FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Done'),
      ),
      children: [
        Text('Your invite is ready', style: textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Send the link to your partner. If they already have the app, '
          'they can enter the code instead.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Invite code', style: textTheme.bodySmall),
              const SizedBox(height: 4),
              SelectableText(invite.token, style: textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(
                invite.sharesAllGoals
                    ? 'Shares all your active goals'
                    : 'Shares one goal',
                style: textTheme.bodySmall,
              ),
              Text(
                'Expires ${formatShortDate(invite.expiresAt)}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _copy(context, invite.inviteUrl, 'Link'),
          icon: const Icon(Icons.link_rounded),
          label: const Text('Copy link'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _copy(context, invite.token, 'Code'),
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy code'),
        ),
      ],
    );
  }
}

/// "Enter invite code" flow, for the person who received an invite.
/// Accepts the bare code or the whole link.
Future<void> enterInviteCode(BuildContext context, WidgetRef ref) async {
  final input = await showDialog<String>(
    context: context,
    builder: (_) => const _EnterCodeDialog(),
  );
  if (input == null || input.trim().isEmpty) return;

  try {
    await ref
        .read(accountabilityRepositoryProvider)
        .acceptInvite(inviteTokenFrom(input));
    ref
      ..invalidate(partnerProvider)
      ..invalidate(partnerSummaryProvider);
    if (context.mounted) showSnack(context, "You're now partners!");
  } catch (e) {
    if (context.mounted) {
      showSnack(context, errorMessage(e, "That code didn't work."));
    }
  }
}

class _EnterCodeDialog extends StatefulWidget {
  const _EnterCodeDialog();

  @override
  State<_EnterCodeDialog> createState() => _EnterCodeDialogState();
}

class _EnterCodeDialogState extends State<_EnterCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter invite code'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        autocorrect: false,
        decoration: const InputDecoration(hintText: 'Paste the code or link'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Join'),
        ),
      ],
    );
  }
}

String formatShortDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final local = d.toLocal();
  return '${months[local.month - 1]} ${local.day}';
}
