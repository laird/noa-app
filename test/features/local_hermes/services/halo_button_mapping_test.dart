import 'package:brilliant_msg/rx/click.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/services/halo_button_mapping.dart';

void main() {
  test('single press advances Hermes text pages, otherwise cycles views', () {
    expect(
      mapHaloButton(
        type: ClickType.single,
        view: HaloAmbientView.hermes,
        hasMoreTextPages: true,
      ),
      HaloButtonAction.nextTextPage,
    );
    expect(
      mapHaloButton(
        type: ClickType.single,
        view: HaloAmbientView.hermes,
        hasMoreTextPages: false,
      ),
      HaloButtonAction.cycleView,
    );
    expect(
      mapHaloButton(
        type: ClickType.single,
        view: HaloAmbientView.swarm,
        hasMoreTextPages: true,
      ),
      HaloButtonAction.cycleView,
    );
  });

  test('double press toggles Hermes, long press refreshes graphics', () {
    expect(
      mapHaloButton(
        type: ClickType.double,
        view: HaloAmbientView.swarm,
        hasMoreTextPages: false,
      ),
      HaloButtonAction.toggleHermes,
    );
    expect(
      applyHaloButtonView(
        action: HaloButtonAction.toggleHermes,
        view: HaloAmbientView.hermes,
      ),
      HaloAmbientView.swarm,
    );
    expect(
      mapHaloButton(
        type: ClickType.long,
        view: HaloAmbientView.managers,
        hasMoreTextPages: false,
      ),
      HaloButtonAction.refreshGraphic,
    );
  });
}
