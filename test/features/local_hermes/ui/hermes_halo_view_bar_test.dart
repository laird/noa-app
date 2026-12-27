import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';
import 'package:noa/features/local_hermes/models/hermes_halo_view_state.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_view_bar.dart';

class _FakeViewNotifier extends HermesHaloViewNotifier {
  _FakeViewNotifier(this._initial);

  final HermesHaloViewState _initial;
  HaloAmbientView? lastSet;

  @override
  HermesHaloViewState build() => _initial;

  @override
  void setView(HaloAmbientView view) {
    lastSet = view;
    state = state.copyWith(view: view);
  }

  @override
  void cycleView() {
    setView(state.view.next);
  }
}

void main() {
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

  testWidgets('view pills show badges and preview cycles views', (
    tester,
  ) async {
    final notifier = _FakeViewNotifier(
      HermesHaloViewState(
        view: HaloAmbientView.swarm,
        pngBytes: Uint8List.fromList(base64Decode(png)),
        summary: const HaloSwarmSummary(attention: 2, decisions: 1),
        hermes: const HaloHermesStatus(unread: 4),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [hermesHaloViewProvider.overrideWith(() => notifier)],
        child: const MaterialApp(home: Scaffold(body: HermesHaloViewBar())),
      ),
    );

    expect(find.byKey(const Key('hermes_view_swarm')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byKey(const Key('hermes_view_refresh')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hermes_view_preview')));
    await tester.pump();
    expect(notifier.lastSet, HaloAmbientView.hermes);
  });
}
