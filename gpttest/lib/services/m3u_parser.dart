import '../core/models.dart';

class M3uParser {
  List<MediaItem> parse(String playlist) {
    final items = <MediaItem>[];
    String? title;
    String category = 'Uncategorized';
    String? logo;
    for (final raw in playlist.split(RegExp(r'\\r?\\n'))) {
      final line = raw.trim();
      if (line.startsWith('#EXTINF:')) {
        title = _attribute(line, 'tvg-name') ?? line.substring(line.lastIndexOf(',') + 1).trim();
        category = _attribute(line, 'group-title') ?? 'Uncategorized';
        logo = _attribute(line, 'tvg-logo');
      } else if (!line.startsWith('#') && line.isNotEmpty && title != null) {
        final uri = Uri.tryParse(line);
        if (uri != null && uri.hasScheme) {
          items.add(MediaItem(
            id: 'm3u_${items.length}_${uri.path.hashCode}',
            title: title,
            kind: ContentKind.live,
            streamUrl: uri,
            category: category,
            posterUrl: logo,
          ));
        }
        title = null;
      }
    }
    return items;
  }

  String? _attribute(String value, String name) {
    final match = RegExp('$name="([^"]*)"').firstMatch(value);
    return match?.group(1)?.trim().isEmpty ?? true ? null : match!.group(1);
  }
}
