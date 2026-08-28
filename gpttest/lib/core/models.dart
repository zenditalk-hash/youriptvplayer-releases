enum ContentKind { live, movie, series, episode }

class MediaItem {
  const MediaItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.streamUrl,
    this.posterUrl,
    this.category = 'Uncategorized',
    this.description = '',
    this.duration = Duration.zero,
    this.progress = Duration.zero,
    this.isFavorite = false,
    this.epgNow,
    this.epgNext,
  });

  final String id;
  final String title;
  final ContentKind kind;
  final Uri streamUrl;
  final String? posterUrl;
  final String category;
  final String description;
  final Duration duration;
  final Duration progress;
  final bool isFavorite;
  final Programme? epgNow;
  final Programme? epgNext;

  MediaItem copyWith({Duration? progress, bool? isFavorite}) => MediaItem(
        id: id,
        title: title,
        kind: kind,
        streamUrl: streamUrl,
        posterUrl: posterUrl,
        category: category,
        description: description,
        duration: duration,
        progress: progress ?? this.progress,
        isFavorite: isFavorite ?? this.isFavorite,
        epgNow: epgNow,
        epgNext: epgNext,
      );
}

class Programme {
  const Programme({required this.title, required this.startsAt, required this.endsAt});
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
}

class IptvProfile {
  const IptvProfile({
    required this.id,
    required this.name,
    required this.serverUrl,
    required this.username,
    this.password,
    this.m3uUrl,
    this.epgUrl,
  });

  final String id;
  final String name;
  final Uri serverUrl;
  final String username;
  final String? password;
  final Uri? m3uUrl;
  final Uri? epgUrl;

  bool get isXtream => password != null;
}

class PlaybackSettings {
  const PlaybackSettings({
    this.networkCachingMs = 1500,
    this.enableHardwareAcceleration = true,
    this.preferredAudioLanguage = '',
    this.preferredSubtitleLanguage = '',
    this.retryAttempts = 3,
  });
  final int networkCachingMs;
  final bool enableHardwareAcceleration;
  final String preferredAudioLanguage;
  final String preferredSubtitleLanguage;
  final int retryAttempts;
}
