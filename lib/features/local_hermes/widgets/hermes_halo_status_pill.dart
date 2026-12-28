import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/models/local_hermes_halo_state.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';

class HermesHaloStatusPill extends ConsumerWidget {
  const HermesHaloStatusPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final halo = ref.watch(localHermesHaloProvider);
    final color = switch (halo.phase) {
      LocalHermesHaloPhase.connected => AppColors.success,
      LocalHermesHaloPhase.searching ||
      LocalHermesHaloPhase.connecting => AppColors.tertiary,
      LocalHermesHaloPhase.error => AppColors.accent,
      LocalHermesHaloPhase.disconnected => AppColors.iconGrey,
    };

    return TextButton(
      key: const Key('hermes_halo_status_pill'),
      onPressed: () => _onTap(context, ref, halo),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            halo.compactLabel,
            style: AppTheme.textBodySmall.copyWith(
              color: AppColors.textOnPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onTap(
    BuildContext context,
    WidgetRef ref,
    LocalHermesHaloState halo,
  ) async {
    final notifier = ref.read(localHermesHaloProvider.notifier);
    if (halo.isConnected) {
      await notifier.disconnect();
      return;
    }
    await notifier.attachExistingIfPresent();
    if (ref.read(localHermesHaloProvider).isConnected) {
      return;
    }
    await notifier.startScan();
    if (!context.mounted) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.appSurfaceDark,
      builder: (context) => const _HaloScanSheet(),
    );
    await notifier.stopScan();
  }
}

class _HaloScanSheet extends ConsumerWidget {
  const _HaloScanSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final halo = ref.watch(localHermesHaloProvider);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Connect Halo',
            style: AppTheme.textTitleMedium.copyWith(
              color: AppColors.textOnPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            halo.phase == LocalHermesHaloPhase.searching
                ? 'Searching for Halo glasses...'
                : 'Tap a Halo to connect.',
            style: AppTheme.textBodySmall.copyWith(
              color: AppColors.textOnPrimary,
            ),
          ),
          if (halo.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              halo.errorMessage!,
              style: AppTheme.textBodySmall.copyWith(color: AppColors.accent),
            ),
          ],
          const SizedBox(height: 12),
          if (halo.discovered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final device in halo.discovered)
              ListTile(
                key: Key('hermes_halo_device_${device.device.remoteId}'),
                title: Text(
                  device.device.advName.isEmpty
                      ? 'Halo'
                      : device.device.advName,
                  style: AppTheme.textBodyLarge.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  await ref
                      .read(localHermesHaloProvider.notifier)
                      .connect(device);
                },
              ),
        ],
      ),
    );
  }
}
