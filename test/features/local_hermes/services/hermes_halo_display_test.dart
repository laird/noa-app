import 'package:brilliant_msg/tx/text_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/controllers/display/hud_text_wrap.dart';
import 'package:noa/features/local_hermes/services/hermes_halo_display.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('short reply stays on one Halo page', () async {
    final pages = await HermesHaloDisplay.paginate('Hello from Hermes');
    expect(pages, hasLength(1));
    expect(pages.single.lines.join(' '), contains('Hello from Hermes'));
    expect(pages.single.hasMultiplePages, isFalse);
  });

  test('long reply paginates for the 182x120 HUD body', () {
    final text = List.filled(80, 'Hermes').join(' ');
    final pages = HermesHaloDisplay.paginateHud(text);
    expect(pages.length, greaterThan(1));
    final maxLines = HudTextWrap.maxLinesFor(
      height: HudTextWrap.textBodyHeight,
      charH: HermesHaloDisplay.hudFontSize,
    );
    for (final page in pages) {
      expect(page.lines.length, lessThanOrEqualTo(maxLines));
      for (final line in page.lines) {
        expect(
          line.length,
          lessThanOrEqualTo(
            HudTextWrap.maxColsFor(
              width: HudTextWrap.textBodyWidth,
              charW: HermesHaloDisplay.hudFontSize,
            ),
          ),
        );
      }
    }
    expect(pages.first.index, 0);
    expect(pages.last.total, pages.length);
  });

  test('CircularTextLayout keeps lines inside the 256 circle', () {
    final layout = HermesHaloDisplay.circularLayout();
    expect(layout.width, 256);
    expect(layout.height, 256);
    final mid = layout.getLineLayout(128, 20);
    expect(mid, isNotNull);
    expect(mid!.width, lessThan(256));
    final edge = layout.getLineLayout(2, 20);
    expect(edge == null || edge.width < mid.width, isTrue);
  });

  test('TxTextPage CircularTextLayout splits a long reply', () async {
    final pager = TxTextPage(
      layout: HermesHaloDisplay.circularLayout(),
      text: List.filled(60, 'Halo display line').join(' '),
    );
    var pages = 0;
    while (pager.hasMoreText) {
      final page = await pager.measureNextPage();
      if (page == null) {
        break;
      }
      pages++;
      expect(page.lineTexts, isNotEmpty);
    }
    expect(pages, greaterThan(1));
  });
}
