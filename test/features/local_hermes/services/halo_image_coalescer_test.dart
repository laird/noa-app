import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/halo_image_coalescer.dart';

void main() {
  test('drops intermediate frames while a transfer is in flight', () async {
    final coalescer = HaloImageCoalescer();
    final sent = <int>[];
    final first = coalescer.submit(Uint8List.fromList([1]), (frame) async {
      sent.add(frame.first);
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await Future<void>.delayed(const Duration(milliseconds: 5));
    unawaitedSubmit(coalescer, [2], sent);
    unawaitedSubmit(coalescer, [3], sent);
    await first;
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(sent, [1, 3]);
    expect(coalescer.droppedCount, 1);
    expect(coalescer.sentCount, 2);
  });
}

void unawaitedSubmit(
  HaloImageCoalescer coalescer,
  List<int> bytes,
  List<int> sent,
) {
  coalescer.submit(Uint8List.fromList(bytes), (frame) async {
    sent.add(frame.first);
  });
}
