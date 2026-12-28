import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/providers/hermes_chat_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_status_pill.dart';

Future<void> showLocalHermesSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.appSurfaceDark,
    builder: (context) => const LocalHermesSettingsSheet(),
  );
}

class LocalHermesSettingsSheet extends ConsumerStatefulWidget {
  const LocalHermesSettingsSheet({super.key});

  @override
  ConsumerState<LocalHermesSettingsSheet> createState() =>
      _LocalHermesSettingsSheetState();
}

class _LocalHermesSettingsSheetState
    extends ConsumerState<LocalHermesSettingsSheet> {
  late final TextEditingController _urlController;
  late final TextEditingController _tokenController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(hermesChatProvider);
    _urlController = TextEditingController(text: state.wsUrl);
    _tokenController = TextEditingController();
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(hermesChatProvider.notifier)
          .saveSettings(
            wsUrl: _urlController.text.trim().isEmpty
                ? LocalHermesConstants.defaultWsUrl
                : _urlController.text.trim(),
            token: _tokenController.text,
          );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(hermesChatProvider);
    final standalone = ref.watch(localHermesStandaloneLaunchProvider);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Local Hermes',
              style: AppTheme.textTitleMedium.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Connect over Tailscale to the Hermes bridge on nuc-1. '
              'The token stays in secure storage on this phone.',
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: HermesHaloStatusPill(),
            ),
            const SizedBox(height: 8),
            Text(
              ref.watch(localHermesHaloProvider).isConnected
                  ? 'Halo is connected. Hermes replies show on the round display.'
                  : 'Tap Halo to scan and pair. Hold the Halo button to enter pairing mode.',
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('hermes_ws_url_field'),
              controller: _urlController,
              style: AppTheme.textBodyMedium.copyWith(
                color: AppColors.textPrimaryLight,
              ),
              decoration: const InputDecoration(
                labelText: 'WebSocket URL',
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('hermes_token_field'),
              controller: _tokenController,
              obscureText: true,
              style: AppTheme.textBodyMedium.copyWith(
                color: AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                labelText: chat.hasToken
                    ? 'Bridge token (saved — enter to replace)'
                    : 'Bridge token',
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('hermes_test_connection'),
              onPressed: () {
                ref
                    .read(hermesChatProvider.notifier)
                    .testConnection(wsUrl: _urlController.text.trim());
              },
              child: const Text('Test connection'),
            ),
            if (chat.healthMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                chat.healthMessage!,
                key: const Key('hermes_health_message'),
                style: AppTheme.textBodySmall.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('hermes_save_settings'),
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save and reconnect'),
            ),
            if (!standalone) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(localHermesEnabledProvider.notifier)
                      .setEnabled(false);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Use full Noa app'),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'To open the full Noa app, turn Local Hermes off and restart.',
                style: AppTheme.textBodySmall.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(hermesSettingsStoreProvider)
                      .saveEnabled(false);
                },
                child: const Text('Turn off Local Hermes on next launch'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
