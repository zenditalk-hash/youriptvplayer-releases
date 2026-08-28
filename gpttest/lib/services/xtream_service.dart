import 'package:dio/dio.dart';

import '../core/models.dart';

class XtreamService {
  XtreamService({Dio? client}) : _client = client ?? Dio();
  final Dio _client;

  Future<void> validate(IptvProfile profile) async {
    final response = await _client.getUri(_api(profile, 'player_api.php'), queryParameters: <String, String>{
      'username': profile.username,
      'password': profile.password ?? '',
    });
    final data = response.data as Map<String, dynamic>;
    if (data['user_info']?['auth'] != 1 && data['user_info']?['auth'] != '1') {
      throw StateError('Provider rejected these Xtream Codes credentials.');
    }
  }

  Future<List<MediaItem>> fetch(IptvProfile profile, ContentKind kind) async {
    final action = switch (kind) {
      ContentKind.live => 'get_live_streams',
      ContentKind.movie => 'get_vod_streams',
      ContentKind.series => 'get_series',
      ContentKind.episode => 'get_vod_streams',
    };
    final response = await _client.getUri(_api(profile, 'player_api.php'), queryParameters: <String, String>{
      'username': profile.username,
      'password': profile.password ?? '',
      'action': action,
    });
    final list = response.data as List<dynamic>;
    return list.cast<Map<String, dynamic>>().map((json) => _map(profile, json, kind)).toList();
  }

  Uri _api(IptvProfile profile, String path) => profile.serverUrl.replace(path: path);

  MediaItem _map(IptvProfile profile, Map<String, dynamic> data, ContentKind kind) {
    final id = (data['stream_id'] ?? data['series_id'] ?? data['num']).toString();
    final extension = data['container_extension'] ?? 'ts';
    final typePath = kind == ContentKind.live ? 'live' : 'movie';
    final streamUri = profile.serverUrl.replace(
      path: '$typePath/${profile.username}/${profile.password}/$id.$extension',
    );
    return MediaItem(
      id: '${kind.name}_$id',
      title: (data['name'] ?? 'Untitled').toString(),
      kind: kind,
      streamUrl: streamUri,
      category: (data['category_name'] ?? 'Uncategorized').toString(),
      posterUrl: data['stream_icon']?.toString() ?? data['cover']?.toString(),
      description: (data['plot'] ?? '').toString(),
      duration: Duration(seconds: int.tryParse(data['duration_secs']?.toString() ?? '') ?? 0),
    );
  }
}
