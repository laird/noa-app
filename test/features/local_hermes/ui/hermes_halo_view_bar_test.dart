import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noa/features/local_hermes/models/halo_spatial.dart';
import 'package:noa/features/local_hermes/models/hermes_halo_view_state.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_view_bar.dart';

class _FakeViewNotifier extends HermesHaloViewNotifier {
  _FakeViewNotifier(this._initial);

  final HermesHaloViewState _initial;
  int lookUps = 0;
  int lookDowns = 0;

  @override
  HermesHaloViewState build() => _initial;

  @override
  void lookUpLevel() {
    lookUps++;
  }

  @override
  void lookDownLevel() {
    lookDowns++;
  }
}

void main() {
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

  testWidgets('spatial preview, D-pad, pin, and breadcrumb are shown', (
    tester,
  ) async {
    final notifier = _FakeViewNotifier(
      HermesHaloViewState(
        cursor: const HaloNavCursor(level: 1, slot: 'agents', pinned: true),
        pngBytes: Uint8List.fromList(base64Decode(png)),
        breadcrumb: 'agents',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [hermesHaloViewProvider.overrideWith(() => notifier)],
        child: const MaterialApp(home: Scaffold(body: HermesHaloViewBar())),
      ),
    );

    expect(find.byKey(const Key('hermes_view_preview')), findsOneWidget);
    expect(find.byKey(const Key('hermes_nav_up')), findsOneWidget);
    expect(find.byKey(const Key('hermes_nav_pin')), findsOneWidget);
    expect(find.text('agents  ·  pinned'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hermes_nav_up')));
    await tester.pump();
    expect(notifier.lookUps, 1);

    await tester.tap(find.byKey(const Key('hermes_view_preview')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(notifier.lookUps, 2);
  });
}
