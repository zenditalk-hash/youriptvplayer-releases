import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import '../features/authentication/login_page.dart';
import '../features/home/content_grid.dart';
import '../player/player_page.dart';
import '../services/content_repository.dart';
import '../services/diagnostics_service.dart';
import '../services/epg_service.dart';
import '../services/profile_store.dart';
import '../services/watch_state_store.dart';

class StreamForgeApp extends StatelessWidget {
  const StreamForgeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'StreamForge',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const _Bootstrap(),
      );
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<List<IptvProfile>> _profiles = ProfileStore().load();
  @override
  Widget build(BuildContext context) => FutureBuilder<List<IptvProfile>>(
        future: _profiles,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          if (snapshot.data!.isEmpty) return LoginPage(onConnected: (_) => setState(() {}));
          return HomeShell(profiles: snapshot.data!);
        },
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.profiles});
  final List<IptvProfile> profiles;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _repository = ContentRepository();
  final _watch = WatchStateStore();
  late final List<IptvProfile> _profiles = List<IptvProfile>.of(widget.profiles);
  late IptvProfile _profile = _profiles.first;
  final Map<ContentKind, List<MediaItem>> _catalogue = <ContentKind, List<MediaItem>>{};
  Set<String> _favoriteIds = <String>{};
  List<String> _historyIds = <String>[];
  var _section = 0;
  var _search = '';
  var _loading = true;
  PlaybackSettings _settings = const PlaybackSettings();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait(<Future<List<MediaItem>>>[
        _repository.load(_profile, ContentKind.live),
        _repository.load(_profile, ContentKind.movie),
        _repository.load(_profile, ContentKind.series),
      ]);
      _catalogue
        ..clear()
        ..[ContentKind.live] = results[0]
        ..[ContentKind.movie] = results[1]
        ..[ContentKind.series] = results[2];
      _favoriteIds = await _watch.favorites();
      _historyIds = await _watch.historyIds();
    } catch (error) {
      await DiagnosticsService.instance.error('Catalog synchronization failed: $error');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not load catalog: $error')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<MediaItem> get _all => _catalogue.values.expand((items) => items).map(_decorate).toList();
  MediaItem _decorate(MediaItem item) => item.copyWith(isFavorite: _favoriteIds.contains(item.id));
  List<MediaItem> get _visible {
    final source = switch (_section) {
      1 => _catalogue[ContentKind.live] ?? <MediaItem>[],
      2 => _catalogue[ContentKind.movie] ?? <MediaItem>[],
      3 => _catalogue[ContentKind.series] ?? <MediaItem>[],
      4 => _all.where((item) => _favoriteIds.contains(item.id)).toList(),
      5 => _historyIds.map((id) => _all.where((item) => item.id == id).firstOrNull).whereType<MediaItem>().toList(),
      _ => _all,
    };
    final query = _search.toLowerCase().trim();
    return source.where((item) => query.isEmpty || item.title.toLowerCase().contains(query) || item.category.toLowerCase().contains(query)).map(_decorate).toList();
  }

  String get _title => <String>['Discover', 'Live TV', 'Movies', 'Series', 'Favorites', 'Recently watched', 'TV Guide', 'Settings'][_section];

  Future<void> _open(MediaItem item) async {
    await _watch.recordOpened(item.id);
    if (mounted) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlayerPage(item: item, settings: _settings)));
      _historyIds = await _watch.historyIds();
      if (mounted) setState(() {});
    }
  }

  Future<void> _toggleFavorite(MediaItem item) async {
    await _watch.toggleFavorite(item.id);
    _favoriteIds = await _watch.favorites();
    if (mounted) setState(() {});
  }

  Future<void> _addProfile() async {
    final profile = await Navigator.of(context).push<IptvProfile>(
      MaterialPageRoute<IptvProfile>(
        builder: (context) => LoginPage(onConnected: (connected) => Navigator.of(context).pop(connected)),
      ),
    );
    if (profile == null || !mounted) return;
    setState(() {
      _profiles.add(profile);
      _profile = profile;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Row(children: <Widget>[
          _Sidebar(section: _section, onSelected: (value) => setState(() => _section = value)),
          Expanded(
            child: Column(children: <Widget>[
              _TopBar(
                title: _title,
                profile: _profile,
                profiles: _profiles,
                onProfileChanged: (profile) {
                  setState(() => _profile = profile);
                  _load();
                },
                onSearch: (value) => setState(() => _search = value),
                onRefresh: _load,
                onAddProfile: _addProfile,
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _section == 6
                        ? _EpgPage(profile: _profile)
                        : _section == 7
                            ? _SettingsPage(settings: _settings, onChanged: (settings) => setState(() => _settings = settings))
                            : _ContentPage(title: _title, items: _visible, onOpen: _open, onFavorite: _toggleFavorite),
              ),
            ]),
          ),
        ]),
      );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.section, required this.onSelected});
  final int section;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    const destinations = <(IconData, String)>[
      (Icons.home_rounded, 'Home'), (Icons.live_tv_rounded, 'Live TV'), (Icons.movie_outlined, 'Movies'),
      (Icons.tv_rounded, 'Series'), (Icons.favorite_outline, 'Favorites'), (Icons.history, 'History'), (Icons.calendar_month_outlined, 'TV Guide'), (Icons.settings_outlined, 'Settings'),
    ];
    return Container(
      width: 224,
      color: AppTheme.surface,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        const Padding(
          padding: EdgeInsets.fromLTRB(10, 12, 10, 28),
          child: Row(children: <Widget>[Icon(Icons.play_circle_fill_rounded, color: AppTheme.accent, size: 30), SizedBox(width: 10), Text('STREAMFORGE', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2))]),
        ),
        ...List.generate(destinations.length, (index) {
          final destination = destinations[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: ListTile(
              selected: section == index,
              selectedTileColor: AppTheme.accent.withOpacity(.20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              leading: Icon(destination.$1), title: Text(destination.$2), onTap: () => onSelected(index),
            ),
          );
        }),
        const Spacer(),
        const Text('Native VLC playback', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.profile, required this.profiles, required this.onProfileChanged, required this.onSearch, required this.onRefresh, required this.onAddProfile});
  final String title;
  final IptvProfile profile;
  final List<IptvProfile> profiles;
  final ValueChanged<IptvProfile> onProfileChanged;
  final ValueChanged<String> onSearch;
  final VoidCallback onRefresh;
  final VoidCallback onAddProfile;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 22, 28, 18),
        child: Row(children: <Widget>[
          Expanded(child: Text(title, style: Theme.of(context).textTheme.displaySmall)),
          SizedBox(width: 300, child: TextField(onChanged: onSearch, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search channels and titles'))),
          const SizedBox(width: 12),
          IconButton(onPressed: onRefresh, tooltip: 'Refresh library', icon: const Icon(Icons.refresh)),
          IconButton(onPressed: onAddProfile, tooltip: 'Add profile', icon: const Icon(Icons.person_add_alt_1)),
          const SizedBox(width: 8),
          DropdownButton<IptvProfile>(
            value: profile,
            underline: const SizedBox.shrink(),
            items: profiles.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
            onChanged: (value) { if (value != null) onProfileChanged(value); },
          ),
        ]),
      );
}

class _ContentPage extends StatelessWidget {
  const _ContentPage({required this.title, required this.items, required this.onOpen, required this.onFavorite});
  final String title;
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onOpen;
  final ValueChanged<MediaItem> onFavorite;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Padding(padding: const EdgeInsets.fromLTRB(28, 0, 28, 18), child: Text('${items.length} available', style: const TextStyle(color: AppTheme.textMuted))),
        Expanded(child: ContentGrid(items: items, onOpen: onOpen, onFavorite: onFavorite)),
      ]);
}

class _EpgPage extends StatelessWidget {
  const _EpgPage({required this.profile});
  final IptvProfile profile;

  @override
  Widget build(BuildContext context) {
    if (profile.epgUrl == null) {
      return const Center(child: Text('Add an XMLTV URL to this profile to populate the TV Guide.'));
    }
    return FutureBuilder<Map<String, List<Programme>>>(
      future: EpgService().fetch(profile.epgUrl!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final schedule = snapshot.data!;
        if (schedule.isEmpty) return const Center(child: Text('No programmes found in this XMLTV feed.'));
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
          itemCount: schedule.length,
          itemBuilder: (context, index) {
            final entry = schedule.entries.elementAt(index);
            final programmes = entry.value..sort((a, b) => a.startsAt.compareTo(b.startsAt));
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: programmes.take(8).map((show) => Chip(label: Text('${_clock(show.startsAt)}  ${show.title}'))).toList(),
                  ),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  String _clock(DateTime value) => '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.settings, required this.onChanged});
  final PlaybackSettings settings;
  final ValueChanged<PlaybackSettings> onChanged;
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(28),
        children: <Widget>[
          const Text('Playback', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          SwitchListTile(
            value: settings.enableHardwareAcceleration,
            onChanged: (value) => onChanged(PlaybackSettings(networkCachingMs: settings.networkCachingMs, enableHardwareAcceleration: value, preferredAudioLanguage: settings.preferredAudioLanguage, preferredSubtitleLanguage: settings.preferredSubtitleLanguage, retryAttempts: settings.retryAttempts)),
            title: const Text('Hardware acceleration'), subtitle: const Text('Uses libVLC hardware decoding where the GPU and driver support it.'),
          ),
          ListTile(
            title: const Text('Network buffer'), subtitle: Text('${settings.networkCachingMs} ms'),
            trailing: SizedBox(width: 220, child: Slider(value: settings.networkCachingMs.toDouble(), min: 300, max: 5000, divisions: 47, onChanged: (value) => onChanged(PlaybackSettings(networkCachingMs: value.round(), enableHardwareAcceleration: settings.enableHardwareAcceleration, preferredAudioLanguage: settings.preferredAudioLanguage, preferredSubtitleLanguage: settings.preferredSubtitleLanguage, retryAttempts: settings.retryAttempts)))),
          ),
          const Divider(height: 40),
          const Text('Subtitles & audio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextFormField(initialValue: settings.preferredAudioLanguage, decoration: const InputDecoration(labelText: 'Preferred audio language (e.g. eng)')),
          const SizedBox(height: 12),
          TextFormField(initialValue: settings.preferredSubtitleLanguage, decoration: const InputDecoration(labelText: 'Preferred subtitle language (e.g. eng)')),
          const Divider(height: 40),
          const Text('Diagnostics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          const Text('Playback events are recorded locally with provider credentials redacted. Open the player to inspect native VLC state during playback.'),
        ],
      );
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
