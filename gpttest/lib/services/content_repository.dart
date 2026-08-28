import 'package:dio/dio.dart';

import '../core/models.dart';
import 'm3u_parser.dart';
import 'xtream_service.dart';

class ContentRepository {
  ContentRepository({XtreamService? xtream, Dio? client})
      : _xtream = xtream ?? XtreamService(),
        _client = client ?? Dio();
  final XtreamService _xtream;
  final Dio _client;

  Future<List<MediaItem>> load(IptvProfile profile, ContentKind kind) async {
    if (profile.isXtream) return _xtream.fetch(profile, kind);
    if (kind != ContentKind.live || profile.m3uUrl == null) return <MediaItem>[];
    final response = await _client.getUri<String>(profile.m3uUrl!);
    return M3uParser().parse(response.data ?? '');
  }
}
