import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';

class HermesHaloViewBar extends ConsumerWidget {
  const HermesHaloViewBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(hermesHaloViewProvider);
    final halo = ref.watch(localHermesHaloProvider);
    final page = halo.currentPage;
    final notifier = ref.read(hermesHaloViewProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          _SpatialPreview(
            pngBytes: view.pngBytes,
            hermesHud: view.hermesHud,
            hudText: page?.text ?? 'Hermes',
            onLookUp: notifier.lookUpLevel,
            onLookDown: notifier.lookDownLevel,
            onLeft: notifier.moveLeft,
            onRight: notifier.moveRight,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PadButton(
                key: const Key('hermes_nav_left'),
                label: '◀',
                onTap: notifier.moveLeft,
              ),
              _PadButton(
                key: const Key('hermes_nav_up'),
                label: '▲',
                onTap: notifier.lookUpLevel,
              ),
              _PadButton(
                key: const Key('hermes_nav_pin'),
                label: view.pinned ? 'Unpin' : 'Pin',
                onTap: notifier.togglePinned,
              ),
              _PadButton(
                key: const Key('hermes_nav_down'),
                label: '▼',
                onTap: notifier.lookDownLevel,
              ),
              _PadButton(
                key: const Key('hermes_nav_right'),
                label: '▶',
                onTap: notifier.moveRight,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _breadcrumb(view.breadcrumb, view.pinned),
            key: const Key('hermes_nav_breadcrumb'),
            textAlign: TextAlign.center,
            style: AppTheme.textBodySmall.copyWith(
              color: AppColors.textOnPrimary,
            ),
          ),
          if (view.agentStatus != null) ...[
            const SizedBox(height: 4),
            Text(
              view.agentStatus!,
              key: const Key('hermes_agent_status'),
              textAlign: TextAlign.center,
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _breadcrumb(String breadcrumb, bool pinned) {
    final text = breadcrumb.isEmpty ? 'L1' : breadcrumb;
    return pinned ? '$text  ·  pinned' : text;
  }
}

class _SpatialPreview extends StatefulWidget {
  const _SpatialPreview({
    required this.pngBytes,
    required this.hermesHud,
    required this.hudText,
    required this.onLookUp,
    required this.onLookDown,
    required this.onLeft,
    required this.onRight,
  });

  final List<int>? pngBytes;
  final bool hermesHud;
  final String hudText;
  final VoidCallback onLookUp;
  final VoidCallback onLookDown;
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  State<_SpatialPreview> createState() => _SpatialPreviewState();
}

class _SpatialPreviewState extends State<_SpatialPreview> {
  Offset? _start;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('hermes_view_preview'),
      onTap: widget.onLookUp,
      onDoubleTap: widget.onLookDown,
      onPanStart: (details) => _start = details.localPosition,
      onPanEnd: (details) {
        final start = _start;
        _start = null;
        if (start == null) {
          return;
        }
      },
      onPanUpdate: (details) {
        final start = _start;
        if (start == null) {
          return;
        }
        final delta = details.localPosition - start;
        if (delta.distance < 28) {
          return;
        }
        _start = null;
        if (delta.dx.abs() > delta.dy.abs()) {
          if (delta.dx < 0) {
            widget.onRight();
          } else {
            widget.onLeft();
          }
          return;
        }
        if (delta.dy < 0) {
          widget.onLookUp();
        } else {
          widget.onLookDown();
        }
      },
      child: ClipOval(
        child: Container(
          width: 120,
          height: 120,
          color: Colors.black,
          alignment: Alignment.center,
          child: widget.hermesHud || widget.pngBytes == null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.hudText,
                    key: const Key('hermes_hud_preview_text'),
                    textAlign: TextAlign.center,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.textBodySmall.copyWith(
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                )
              : Image.memory(
                  Uint8List.fromList(widget.pngBytes!),
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
        ),
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Text(
        label,
        style: AppTheme.textBodyMedium.copyWith(color: AppColors.textOnPrimary),
      ),
    );
  }
}
