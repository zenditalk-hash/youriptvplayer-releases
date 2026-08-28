import 'package:flutter_test/flutter_test.dart';
import 'package:streamforge/core/models.dart';
import 'package:streamforge/services/m3u_parser.dart';

void main() {
  test('parses M3U metadata and preserves the direct stream URL', () {
    const playlist = '''#EXTM3U
#EXTINF:-1 tvg-name="News HD" tvg-logo="https://cdn.example/logo.png" group-title="News",News HD
https://provider.example/live/news.m3u8
''';

    final items = M3uParser().parse(playlist);

    expect(items, hasLength(1));
    expect(items.single.title, 'News HD');
    expect(items.single.category, 'News');
    expect(items.single.kind, ContentKind.live);
    expect(items.single.streamUrl.toString(), 'https://provider.example/live/news.m3u8');
  });
}
