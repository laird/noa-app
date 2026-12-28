import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/hermes_media_strip.dart';

void main() {
  test('strips MEDIA lines and keeps the rest', () {
    expect(
      stripHermesMediaLines('Hello\nMEDIA:photo.png\nWorld'),
      'Hello\nWorld',
    );
  });

  test('falls back to [media] when the message was only media', () {
    expect(stripHermesMediaLines('MEDIA:clip.mp4'), '[media]');
  });
}
