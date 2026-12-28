import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:noa/core/router/route_constants.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/providers/hermes_chat_provider.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/ui/pages/local_hermes_settings_sheet.dart';
import 'package:noa/features/local_hermes/widgets/hermes_connection_banner.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_page_controls.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_status_pill.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_view_bar.dart';
import 'package:noa/features/local_hermes/widgets/hermes_message_bubble.dart';
import 'package:noa/features/local_hermes/widgets/hermes_thinking_indicator.dart';
import 'package:noa/widgets/global/app_background.dart';

class LocalHermesChatPage extends ConsumerStatefulWidget {
  const LocalHermesChatPage({super.key});

  @override
  ConsumerState<LocalHermesChatPage> createState() =>
      _LocalHermesChatPageState();
}

class _LocalHermesChatPageState extends ConsumerState<LocalHermesChatPage>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(hermesChatProvider.notifier).start());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(hermesHaloViewProvider.notifier)
        .setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    _input.clear();
    await ref.read(hermesChatProvider.notifier).sendText(text);
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(hermesChatProvider);
    final spatial = ref.watch(hermesHaloViewProvider);
    final standalone = ref.watch(localHermesStandaloneLaunchProvider);
    ref.listen(hermesChatProvider, (previous, next) {
      if (previous?.messages.length != next.messages.length ||
          previous?.isThinking != next.isThinking) {
        _scrollToEnd();
      }
    });

    return Scaffold(
      backgroundColor: AppBackground.baseColor,
      body: Stack(
        children: [
          const AppBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Row(
                    children: [
                      if (!standalone)
                        IconButton(
                          key: const Key('hermes_back_button'),
                          tooltip: 'Back',
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RouteConstants.login);
                            }
                          },
                          icon: const Icon(
                            Icons.arrow_back,
                            color: AppColors.textOnPrimary,
                          ),
                        )
                      else
                        const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hermes',
                          style: AppTheme.textTitleLarge.copyWith(
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                      ),
                      const HermesHaloStatusPill(),
                      IconButton(
                        key: const Key('hermes_settings_button'),
                        tooltip: 'Local Hermes settings',
                        onPressed: () => showLocalHermesSettingsSheet(context),
                        icon: const Icon(
                          Icons.settings,
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                HermesConnectionBanner(
                  status: chat.status,
                  errorMessage: chat.errorMessage,
                ),
                const HermesHaloViewBar(),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    children: [
                      if (chat.hasMoreHistory)
                        Center(
                          child: TextButton(
                            key: const Key('hermes_load_older'),
                            onPressed: chat.isLoadingOlder
                                ? null
                                : () => ref
                                      .read(hermesChatProvider.notifier)
                                      .loadOlder(),
                            child: Text(
                              chat.isLoadingOlder
                                  ? 'Loading older...'
                                  : 'Load older messages',
                              style: AppTheme.textBodyMedium.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ),
                      if (chat.messages.isEmpty && !chat.isLoadingHistory)
                        Padding(
                          padding: const EdgeInsets.only(top: 48),
                          child: Text(
                            chat.hasToken
                                ? 'Send a message to talk to Hermes.'
                                : 'Open settings and add the bridge token.',
                            textAlign: TextAlign.center,
                            style: AppTheme.textBodyLarge.copyWith(
                              color: AppColors.textOnPrimary,
                            ),
                          ),
                        ),
                      for (final message in chat.messages)
                        HermesMessageBubble(
                          message: message,
                          onButtonTap: (button) {
                            unawaited(
                              ref
                                  .read(hermesChatProvider.notifier)
                                  .selectButton(button),
                            );
                          },
                        ),
                      if (chat.isThinking) const HermesThinkingIndicator(),
                    ],
                  ),
                ),
                const HermesHaloPageControls(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('hermes_chat_input'),
                          controller: _input,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          style: AppTheme.textBodyLarge.copyWith(
                            color: AppColors.textPrimaryLight,
                          ),
                          decoration: InputDecoration(
                            hintText: chat.isThinking && !spatial.isAgentChat
                                ? 'Waiting for Hermes...'
                                : spatial.inputHint,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        key: const Key('hermes_send_button'),
                        onPressed: chat.canSend ? _send : null,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
