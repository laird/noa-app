import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';

class HermesHaloViewBar extends ConsumerWidget {
  const HermesHaloViewBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(hermesHaloViewProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _ViewPill(
            key: const Key('hermes_view_swarm'),
            label: 'Swarm',
            selected: view.view == HaloAmbientView.swarm,
            badge: view.swarmBadge,
            onTap: () => ref
                .read(hermesHaloViewProvider.notifier)
                .setView(HaloAmbientView.swarm),
          ),
          const SizedBox(width: 8),
          _ViewPill(
            key: const Key('hermes_view_hermes'),
            label: 'Hermes',
            selected: view.view == HaloAmbientView.hermes,
            badge: view.hermesBadge,
            onTap: () => ref
                .read(hermesHaloViewProvider.notifier)
                .setView(HaloAmbientView.hermes),
          ),
          const SizedBox(width: 8),
          _ViewPill(
            key: const Key('hermes_view_managers'),
            label: 'Managers',
            selected: view.view == HaloAmbientView.managers,
            badge: view.summary.attention,
            onTap: () => ref
                .read(hermesHaloViewProvider.notifier)
                .setView(HaloAmbientView.managers),
          ),
          const Spacer(),
          if (view.view.showsGraphic)
            IconButton(
              key: const Key('hermes_view_refresh'),
              tooltip: 'Refresh graphic',
              onPressed: () =>
                  ref.read(hermesHaloViewProvider.notifier).refreshGraphic(),
              icon: const Icon(Icons.refresh, color: AppColors.textOnPrimary),
            ),
          GestureDetector(
            key: const Key('hermes_view_preview'),
            onTap: () => ref.read(hermesHaloViewProvider.notifier).cycleView(),
            child: ClipOval(
              child: Container(
                width: 44,
                height: 44,
                color: Colors.black,
                alignment: Alignment.center,
                child: view.pngBytes == null
                    ? Text(
                        view.view.wireName[0].toUpperCase(),
                        style: AppTheme.textBodySmall.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : Image.memory(
                        view.pngBytes!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewPill extends StatelessWidget {
  const _ViewPill({
    super.key,
    required this.label,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                key: Key('hermes_view_badge_$label'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badge',
                  style: AppTheme.textBodySmall.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
