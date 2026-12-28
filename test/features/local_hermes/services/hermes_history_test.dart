import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';
import 'package:noa/features/local_hermes/services/hermes_history.dart';

void main() {
  final newestFirst = [
    {
      'id': 12,
      'role': 'assistant',
      'content': 'newer reply',
      'timestamp': 1700000012,
    },
    {'id': 11, 'role': 'user', 'content': 'newer ask', 'timestamp': 1700000011},
    {
      'id': 10,
      'role': 'assistant',
      'content': 'older reply',
      'timestamp': 1700000010,
    },
  ];

  test('parses history and reverses newest-first into chronological order', () {
    final parsed = parseHermesHistoryMessages({
      '@type': 'history',
      'messages': newestFirst,
    });
    expect(parsed.map((m) => m.id), [12, 11, 10]);

    final chronological = chronologicalHermesHistory(parsed);
    expect(chronological.map((m) => m.id), [10, 11, 12]);
    expect(chronological.first.content, 'older reply');
    expect(chronological.last.role, HermesChatRole.assistant);
  });

  test('prepends an older page and drops duplicate ids', () {
    final current = chronologicalHermesHistory(
      parseHermesHistoryMessages({'messages': newestFirst}),
    );
    final olderPage = parseHermesHistoryMessages({
      'messages': [
        {'id': 10, 'role': 'assistant', 'content': 'older reply'},
        {'id': 9, 'role': 'user', 'content': 'oldest ask'},
      ],
    });

    final merged = prependOlderHermesHistory(
      currentChronological: current,
      olderNewestFirst: olderPage,
    );
    expect(merged.map((m) => m.id), [9, 10, 11, 12]);
    expect(oldestHermesHistoryId(merged), 9);
  });

  test('before_id uses the oldest loaded history id', () {
    final current = chronologicalHermesHistory(
      parseHermesHistoryMessages({'messages': newestFirst}),
    );
    expect(oldestHermesHistoryId(current), 10);
  });
}
