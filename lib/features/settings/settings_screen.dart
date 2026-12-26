import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../domain/services.dart';
import '../../l10n/l10n.dart';
import '../common/widgets.dart';
import 'account_section.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _delete() async {
    final s = context.s;
    final signedIn = AppScope.read(context).account.isSignedIn;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.deleteConfirmTitle),
        content: Text(
          signedIn ? s.deleteConfirmBodyAccount : s.deleteConfirmBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            key: const ValueKey('delete-confirm'),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(s.deleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await AppScope.read(context).deleteEverything();
    if (!mounted) return;
    showMessage(context, deleted ? s.deleteDone : s.deleteFailed);
    if (deleted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final app = AppScope.read(context);
    final services = app.services;
    // Demo-only extras, found by what the services can do, not by class.
    final Object picks = services.picks;
    final Object analytics = services.analytics;
    final EventLog? log = analytics is EventLog ? analytics : null;
    final Listenable? logChanges = analytics is Listenable ? analytics : null;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: PageList(
        children: [
          SectionLabel(s.settingsLanguage),
          ValueListenableBuilder<Locale?>(
            valueListenable: app.localeChoice,
            builder: (context, chosen, _) => Column(
              children: [
                for (final (code, label) in [
                  (null, s.languageSystem),
                  ('en', 'English'),
                  ('de', 'Deutsch'),
                ])
                  ListTile(
                    key: ValueKey('language-${code ?? 'system'}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    trailing: chosen?.languageCode == code
                        ? Icon(Icons.check, color: theme.colorScheme.primary)
                        : null,
                    onTap: () => app.localeChoice.value = code == null
                        ? null
                        : Locale(code),
                  ),
              ],
            ),
          ),

          const AccountSection(),

          SectionLabel(s.settingsPrivacy),
          Text(
            services.accounts != null
                ? s.privacyBodyBackend
                : (services.isDemo ? s.privacyBodyDemo : ''),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('delete-data'),
              icon: const Icon(Icons.delete_outline),
              label: Text(s.settingsDelete),
              onPressed: _delete,
            ),
          ),

          SectionLabel(s.settingsCredits),
          Text(
            services.isDemo ? s.creditsBodyDemo : '',
            style: theme.textTheme.bodyMedium,
          ),

          if (picks is FailureSwitch) ...[
            const SizedBox(height: 16),
            SwitchListTile(
              key: const ValueKey('demo-fail-next'),
              contentPadding: EdgeInsets.zero,
              title: Text(s.demoFailNext),
              value: picks.failNext,
              onChanged: (value) => setState(() => picks.failNext = value),
            ),
          ],

          if (log != null) ...[
            SectionLabel(s.settingsEvents),
            if (logChanges != null)
              ListenableBuilder(
                listenable: logChanges,
                builder: (context, _) => _EventLines(log.lines),
              )
            else
              _EventLines(log.lines),
          ],
        ],
      ),
    );
  }
}

class _EventLines extends StatelessWidget {
  const _EventLines(this.lines);

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (lines.isEmpty) {
      return Text(context.s.eventsEmpty, style: theme.textTheme.bodyMedium);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Newest first; the latest thirty are enough to follow a run.
        for (final line in lines.reversed.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              line,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
      ],
    );
  }
}
