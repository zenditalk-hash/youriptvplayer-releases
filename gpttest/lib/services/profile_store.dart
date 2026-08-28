import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

class ProfileStore {
  static const _profilesKey = 'iptv_profiles_v1';
  static const _credentials = FlutterSecureStorage();

  Future<List<IptvProfile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profilesKey);
    if (raw == null) return <IptvProfile>[];
    final decoded = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    return Future.wait(decoded.map((json) async {
      final id = json['id'] as String;
      return IptvProfile(
        id: id,
        name: json['name'] as String,
        serverUrl: Uri.parse(json['serverUrl'] as String),
        username: json['username'] as String,
        password: await _credentials.read(key: 'profile_password_$id'),
        m3uUrl: json['m3uUrl'] == null ? null : Uri.parse(json['m3uUrl'] as String),
        epgUrl: json['epgUrl'] == null ? null : Uri.parse(json['epgUrl'] as String),
      );
    }));
  }

  Future<void> save(IptvProfile profile) async {
    final profiles = await load();
    final next = <IptvProfile>[...profiles.where((p) => p.id != profile.id), profile];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profilesKey, jsonEncode(next.map(_toJson).toList()));
    if (profile.password != null) {
      await _credentials.write(key: 'profile_password_${profile.id}', value: profile.password);
    }
  }

  Map<String, dynamic> _toJson(IptvProfile p) => <String, dynamic>{
        'id': p.id,
        'name': p.name,
        'serverUrl': p.serverUrl.toString(),
        'username': p.username,
        'm3uUrl': p.m3uUrl?.toString(),
        'epgUrl': p.epgUrl?.toString(),
      };
}
