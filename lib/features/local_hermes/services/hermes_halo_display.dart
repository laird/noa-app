import 'package:brilliant_msg/tx/text_page.dart';
import 'package:noa/controllers/display/hud_text_wrap.dart';
import 'package:noa/core/constants/app_fonts.dart';
import 'package:noa/core/constants/halo_hud_font.dart';

/// One Halo glass page of Hermes reply text.
class HermesHaloPage {
  const HermesHaloPage({
    required this.index,
    required this.total,
    required this.lines,
  });

  final int index;
  final int total;
  final List<String> lines;

  String get text => lines.join('\n');

  bool get hasMultiplePages => total > 1;
}

/// Paginates Hermes replies for the round 256×256 Halo display.
///
/// Uses the SDK [CircularTextLayout] / [TxTextPage] so lines stay inside the
/// circle, then reflows each page through [HudTextWrap] to match Lua
/// `PlainTextView` (182×120 body, 8 px Dogica).
abstract final class HermesHaloDisplay {
  HermesHaloDisplay._();

  static const int glassSize = 256;
  static const int hudFontSize = HaloHudFont.defaultSize;

  static CircularTextLayout circularLayout({int fontSize = 16}) {
    return CircularTextLayout(
      width: glassSize,
      height: glassSize,
      fontSize: fontSize,
      fontFamily: AppFonts.pixel,
    );
  }

  /// Splits [text] into round-display pages.
  static Future<List<HermesHaloPage>> paginate(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final circularPages = await _circularPages(trimmed);
    final hudPages = <List<String>>[];
    for (final circular in circularPages) {
      hudPages.addAll(_hudPages(circular.join('\n')));
    }
    if (hudPages.isEmpty) {
      hudPages.addAll(_hudPages(trimmed));
    }

    return [
      for (var i = 0; i < hudPages.length; i++)
        HermesHaloPage(index: i, total: hudPages.length, lines: hudPages[i]),
    ];
  }

  /// Synchronous HUD-only pagination for tests that cannot drive dart:ui.
  static List<HermesHaloPage> paginateHud(String text) {
    final pages = _hudPages(text);
    return [
      for (var i = 0; i < pages.length; i++)
        HermesHaloPage(index: i, total: pages.length, lines: pages[i]),
    ];
  }

  static Future<List<List<String>>> _circularPages(String text) async {
    final pager = TxTextPage(layout: circularLayout(), text: text);
    final pages = <List<String>>[];
    while (pager.hasMoreText) {
      final page = await pager.measureNextPage();
      if (page == null || page.isEmpty) {
        break;
      }
      pages.add(page.lineTexts);
    }
    return pages;
  }

  static List<List<String>> _hudPages(String text) {
    final maxCols = HudTextWrap.maxColsFor(
      width: HudTextWrap.textBodyWidth,
      charW: hudFontSize,
    );
    final maxLines = HudTextWrap.maxLinesFor(
      height: HudTextWrap.textBodyHeight,
      charH: hudFontSize,
    );
    final lines = _wrapAll(text, maxCols);
    if (lines.isEmpty) {
      return const [];
    }
    final pages = <List<String>>[];
    for (var i = 0; i < lines.length; i += maxLines) {
      final end = i + maxLines > lines.length ? lines.length : i + maxLines;
      pages.add(lines.sublist(i, end));
    }
    return pages;
  }

  /// Word-wrap without the HUD ellipsis clip so later pages keep the rest.
  static List<String> _wrapAll(String text, int maxCols) {
    final normalized = text.replaceAll('\n', ' ').trim();
    if (normalized.isEmpty || maxCols < 1) {
      return const [];
    }
    final lines = <String>[];
    var current = '';
    for (final token in normalized.split(RegExp(r'\s+'))) {
      if (token.length > maxCols) {
        if (current.isNotEmpty) {
          lines.add(current);
          current = '';
        }
        var i = 0;
        while (i < token.length) {
          final end = i + maxCols > token.length ? token.length : i + maxCols;
          lines.add(token.substring(i, end));
          i = end;
        }
        continue;
      }
      if (current.isEmpty) {
        current = token;
        continue;
      }
      if (current.length + 1 + token.length <= maxCols) {
        current = '$current $token';
        continue;
      }
      lines.add(current);
      current = token;
    }
    if (current.isNotEmpty) {
      lines.add(current);
    }
    return lines;
  }
}
