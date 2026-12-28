import 'dart:async';
import 'dart:typed_data';

/// Drops intermediate Halo image frames while a BLE sprite transfer is in flight.
class HaloImageCoalescer {
  bool _inFlight = false;
  Uint8List? _pending;
  int sentCount = 0;
  int droppedCount = 0;

  bool get inFlight => _inFlight;
  Uint8List? get pending => _pending;

  /// Sends [bytes] now, or parks them as the latest frame if a send is running.
  Future<void> submit(
    Uint8List bytes,
    Future<void> Function(Uint8List frame) send,
  ) async {
    if (_inFlight) {
      if (_pending != null) {
        droppedCount++;
      }
      _pending = bytes;
      return;
    }
    _inFlight = true;
    var frame = bytes;
    try {
      while (true) {
        await send(frame);
        sentCount++;
        final next = _pending;
        _pending = null;
        if (next == null) {
          return;
        }
        frame = next;
      }
    } finally {
      _inFlight = false;
    }
  }

  void reset() {
    _pending = null;
    _inFlight = false;
  }
}
