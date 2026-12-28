import 'package:brilliant_msg/rx/click.dart';

enum HaloButtonAction { moveRight, lookUp, lookDown, togglePin, refresh }

/// Maps Halo temple clicks onto the 4-level spatial model.
HaloButtonAction mapHaloButton({
  required ClickType type,
  required int level,
  String? slot,
}) {
  switch (type) {
    case ClickType.single:
      return HaloButtonAction.moveRight;
    case ClickType.double:
      if (level == 3 || (level == 2 && slot == 'hermes')) {
        return HaloButtonAction.lookDown;
      }
      return HaloButtonAction.lookUp;
    case ClickType.long:
      if (level == 0) {
        return HaloButtonAction.refresh;
      }
      return HaloButtonAction.togglePin;
  }
}
