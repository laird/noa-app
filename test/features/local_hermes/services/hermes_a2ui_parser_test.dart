import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/hermes_a2ui_parser.dart';

void main() {
  const replyBatch = [
    {
      '@type': 'createSurface',
      'surfaceId': 'surf-1',
      'catalog': 'https://a2ui.org/specification/v1.0/basic/catalog.json',
    },
    {
      '@type': 'updateComponents',
      'surfaceId': 'surf-1',
      'components': {
        'card': {
          'component': 'Card',
          'children': ['title', 'body'],
        },
        'title': {'component': 'Heading', 'text': 'Hermes'},
        'body': {'component': 'Text', 'text': 'Hello from Hermes'},
      },
    },
    {'@type': 'beginRendering', 'surfaceId': 'surf-1'},
  ];

  test('extracts reply text from components.body.text', () {
    final reply = parseHermesA2uiReply(replyBatch);
    expect(reply, isNotNull);
    expect(reply!.text, 'Hello from Hermes');
    expect(reply.surfaceId, 'surf-1');
    expect(reply.buttons, isEmpty);
  });

  test('parses a JSON string payload', () {
    final reply = parseHermesA2uiReply(
      '[{"@type":"updateComponents","surfaceId":"surf-2","components":{"body":{"component":"Text","text":"Second"}}}]',
    );
    expect(reply!.text, 'Second');
    expect(reply.surfaceId, 'surf-2');
  });

  test('collects optional A2UI buttons', () {
    final reply = parseHermesA2uiReply([
      {
        '@type': 'updateComponents',
        'surfaceId': 'surf-3',
        'components': {
          'body': {'component': 'Text', 'text': 'Pick one'},
          'yesLabel': {'component': 'Text', 'text': 'Yes'},
          'yes': {'component': 'Button', 'child': 'yesLabel'},
          'no': {'component': 'Button', 'text': 'No'},
        },
      },
    ]);
    expect(reply!.text, 'Pick one');
    expect(reply.buttons.map((b) => b.label), ['Yes', 'No']);
    expect(reply.buttons.first.surfaceId, 'surf-3');
  });

  test('returns null for unrelated JSON', () {
    expect(parseHermesA2uiReply({'@type': 'pong'}), isNull);
    expect(parseHermesA2uiReply('not-json'), isNull);
  });
}
