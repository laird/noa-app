import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';

class HermesHaloPageControls extends ConsumerWidget {
  const HermesHaloPageControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final halo = ref.watch(localHermesHaloProvider);
    final page = halo.currentPage;
    if (!halo.isConnected || page == null || !page.hasMultiplePages) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          IconButton(
            key: const Key('hermes_halo_prev_page'),
            onPressed: () =>
                ref.read(localHermesHaloProvider.notifier).previousPage(),
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.textOnPrimary,
            ),
          ),
          Expanded(
            child: Text(
              'Halo page ${page.index + 1}/${page.total}  ·  tap Halo to advance',
              key: const Key('hermes_halo_page_label'),
              textAlign: TextAlign.center,
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
          IconButton(
            key: const Key('hermes_halo_next_page'),
            onPressed: () =>
                ref.read(localHermesHaloProvider.notifier).nextPage(),
            icon: const Icon(
              Icons.chevron_right,
              color: AppColors.textOnPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
