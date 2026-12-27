/// Ambient Halo views pushed by `hermes-halo-bridge`.
enum HaloAmbientView { swarm, hermes, managers }

extension HaloAmbientViewWire on HaloAmbientView {
  String get wireName => name;

  HaloAmbientView get next {
    switch (this) {
      case HaloAmbientView.swarm:
        return HaloAmbientView.hermes;
      case HaloAmbientView.hermes:
        return HaloAmbientView.managers;
      case HaloAmbientView.managers:
        return HaloAmbientView.swarm;
    }
  }

  bool get showsGraphic =>
      this == HaloAmbientView.swarm || this == HaloAmbientView.managers;
}

HaloAmbientView? parseHaloAmbientView(Object? raw) {
  switch (raw) {
    case 'swarm':
      return HaloAmbientView.swarm;
    case 'hermes':
      return HaloAmbientView.hermes;
    case 'managers':
      return HaloAmbientView.managers;
    default:
      return null;
  }
}
