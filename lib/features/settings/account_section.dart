import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/app_state.dart';
import '../../domain/account.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';

/// Optional sign-in: the buttons for a guest, the account and "Sign out"
/// for someone who is signed in. Shows nothing in a build without sign-in.
class AccountSection extends StatefulWidget {
  const AccountSection({super.key});

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  bool _busy = false;

  Future<void> _signIn(SignInProvider provider) async {
    final s = context.s;
    setState(() => _busy = true);
    final outcome = await AppScope.read(context).signIn(provider);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case SignInOutcome.kept:
        showMessage(context, s.signInKept);
      case SignInOutcome.loaded:
        showMessage(context, s.signInLoaded);
        Navigator.of(context).popUntil((route) => route.isFirst);
      case SignInOutcome.loadFailed:
        // The start screen says that loading failed and offers a retry.
        Navigator.of(context).popUntil((route) => route.isFirst);
      case SignInOutcome.cancelled:
        break;
      case SignInOutcome.failed:
        showMessage(context, s.signInFailed);
    }
  }

  Future<void> _signOut() async {
    final s = context.s;
    setState(() => _busy = true);
    final done = await AppScope.read(context).signOut();
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, done ? s.signedOutDone : s.signOutFailed);
    if (done) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.watch(context);
    final account = app.account;
    final providers = app.signInProviders;
    if (!account.isSignedIn && providers.isEmpty) {
      return const SizedBox.shrink();
    }
    final s = context.s;
    final theme = Theme.of(context);
    final provider = account.provider;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(s.settingsAccount),
        if (provider != null) ...[
          Text(
            s.accountSignedIn(provider, account.email),
            key: const ValueKey('account-status'),
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          Text(s.accountSignedInBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('sign-out'),
            icon: const Icon(Icons.logout),
            label: Text(s.signOut),
            onPressed: _busy ? null : _signOut,
          ),
        ] else ...[
          Text(s.accountGuestBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          // Apple asks that its button is at least as easy to find as any
          // other sign-in, so it comes first.
          for (final option in const [
            SignInProvider.apple,
            SignInProvider.google,
          ])
            if (providers.contains(option))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ProviderButton(
                  provider: option,
                  onPressed: _busy ? null : () => _signIn(option),
                ),
              ),
        ],
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}

/// One full-width "Continue with ..." button.
class _ProviderButton extends StatelessWidget {
  const _ProviderButton({required this.provider, required this.onPressed});

  final SignInProvider provider;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = Text(context.s.continueWith(provider));
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      child: switch (provider) {
        // Apple's rules: a black button on light screens, a white one on
        // dark screens.
        SignInProvider.apple => FilledButton.icon(
          key: const ValueKey('sign-in-apple'),
          style: FilledButton.styleFrom(
            backgroundColor: dark ? Colors.white : Colors.black,
            foregroundColor: dark ? Colors.black : Colors.white,
          ),
          icon: const Icon(Icons.apple),
          label: label,
          onPressed: onPressed,
        ),
        SignInProvider.google => OutlinedButton.icon(
          key: const ValueKey('sign-in-google'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
          // Google's rules for this button ask for its own mark.
          icon: SvgPicture.asset(
            'assets/icons/google_logo.svg',
            width: 20,
            height: 20,
            excludeFromSemantics: true,
          ),
          label: label,
          onPressed: onPressed,
        ),
      },
    );
  }
}
