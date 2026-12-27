import 'package:brilliant_msg/rx/click.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';

enum HaloButtonAction { nextTextPage, cycleView, toggleHermes, refreshGraphic }

/// Maps Halo temple clicks to Local Hermes ambient-view actions.
HaloButtonAction mapHaloButton({
  required ClickType type,
  required HaloAmbientView view,
  required bool hasMoreTextPages,
}) {
  switch (type) {
    case ClickType.double:
      return HaloButtonAction.toggleHermes;
    case ClickType.long:
      return HaloButtonAction.refreshGraphic;
    case ClickType.single:
      if (view == HaloAmbientView.hermes && hasMoreTextPages) {
        return HaloButtonAction.nextTextPage;
      }
      return HaloButtonAction.cycleView;
  }
}

HaloAmbientView applyHaloButtonView({
  required HaloButtonAction action,
  required HaloAmbientView view,
}) {
  switch (action) {
    case HaloButtonAction.cycleView:
      return view.next;
    case HaloButtonAction.toggleHermes:
      return view == HaloAmbientView.hermes
          ? HaloAmbientView.swarm
          : HaloAmbientView.hermes;
    case HaloButtonAction.nextTextPage:
    case HaloButtonAction.refreshGraphic:
      return view;
  }
}
