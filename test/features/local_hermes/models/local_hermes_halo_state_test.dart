import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/local_hermes_halo_state.dart';

void main() {
  test('compact label shows battery when connected', () {
    const state = LocalHermesHaloState(
      phase: LocalHermesHaloPhase.connected,
      batteryPercent: 84,
    );
    expect(state.compactLabel, 'Halo 84%');
    expect(state.isConnected, isTrue);
  });

  test('searching and disconnected labels', () {
    expect(
      const LocalHermesHaloState(phase: LocalHermesHaloPhase.searching)
          .compactLabel,
      'Searching',
    );
    expect(const LocalHermesHaloState().compactLabel, 'Halo');
  });
}
