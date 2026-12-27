import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noa/features/local_hermes/models/local_hermes_halo_state.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_page_controls.dart';
import 'package:noa/features/local_hermes/widgets/hermes_halo_status_pill.dart';
import 'package:noa/features/local_hermes/services/hermes_halo_display.dart';

class _FakeHaloNotifier extends LocalHermesHaloNotifier {
  _FakeHaloNotifier(this._initial);

  final LocalHermesHaloState _initial;
  int nextCount = 0;

  @override
  LocalHermesHaloState build() => _initial;

  @override
  Future<void> nextPage() async {
    nextCount++;
  }
}

void main() {
  testWidgets('status pill shows Connected and battery', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localHermesHaloProvider.overrideWith(
            () => _FakeHaloNotifier(
              const LocalHermesHaloState(
                phase: LocalHermesHaloPhase.connected,
                batteryPercent: 76,
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: HermesHaloStatusPill())),
      ),
    );

    expect(find.byKey(const Key('hermes_halo_status_pill')), findsOneWidget);
    expect(find.text('Halo 76%'), findsOneWidget);
  });

  testWidgets('page controls appear for a multi-page Halo reply', (
    tester,
  ) async {
    final pages = HermesHaloDisplay.paginateHud(
      List.filled(80, 'Hermes').join(' '),
    );
    expect(pages.length, greaterThan(1));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localHermesHaloProvider.overrideWith(
            () => _FakeHaloNotifier(
              LocalHermesHaloState(
                phase: LocalHermesHaloPhase.connected,
                pages: pages,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: HermesHaloPageControls()),
        ),
      ),
    );

    expect(find.byKey(const Key('hermes_halo_page_label')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hermes_halo_next_page')));
    await tester.pump();
  });
}
