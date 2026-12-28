import 'package:brilliant_msg/rx/click.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/halo_button_mapping.dart';

void main() {
  test('single press moves right through the carousel or pages', () {
    expect(
      mapHaloButton(type: ClickType.single, level: 1),
      HaloButtonAction.moveRight,
    );
  });

  test('double press drills in, or steps back from L3 and Hermes', () {
    expect(
      mapHaloButton(type: ClickType.double, level: 1),
      HaloButtonAction.lookUp,
    );
    expect(
      mapHaloButton(type: ClickType.double, level: 3, slot: 'agents'),
      HaloButtonAction.lookDown,
    );
    expect(
      mapHaloButton(type: ClickType.double, level: 2, slot: 'hermes'),
      HaloButtonAction.lookDown,
    );
  });

  test('long press toggles pin, or refreshes at L0', () {
    expect(
      mapHaloButton(type: ClickType.long, level: 2),
      HaloButtonAction.togglePin,
    );
    expect(
      mapHaloButton(type: ClickType.long, level: 0),
      HaloButtonAction.refresh,
    );
  });
}
