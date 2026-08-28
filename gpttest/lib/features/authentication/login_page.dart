import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_theme.dart';
import '../../core/models.dart';
import '../../services/profile_store.dart';
import '../../services/xtream_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onConnected});
  final ValueChanged<IptvProfile> onConnected;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: 'My IPTV');
  final _server = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _m3u = TextEditingController();
  final _epg = TextEditingController();
  var _isM3u = false;
  var _busy = false;

  @override
  void dispose() {
    for (final controller in <TextEditingController>[_name, _server, _username, _password, _m3u, _epg]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _connect() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final profile = IptvProfile(
        id: const Uuid().v4(),
        name: _name.text.trim(),
        serverUrl: Uri.parse(_isM3u ? 'https://playlist.local' : _server.text.trim()),
        username: _isM3u ? 'm3u' : _username.text.trim(),
        password: _isM3u ? null : _password.text,
        m3uUrl: _isM3u ? Uri.parse(_m3u.text.trim()) : null,
        epgUrl: _epg.text.trim().isEmpty ? null : Uri.tryParse(_epg.text.trim()),
      );
      if (!_isM3u) await XtreamService().validate(profile);
      await ProfileStore().save(profile);
      widget.onConnected(profile);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Connection failed: $error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(40),
              child: Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  const Icon(Icons.play_circle_fill_rounded, color: AppTheme.accent, size: 52),
                  const SizedBox(height: 20),
                  Text('Bring your own service.', style: Theme.of(context).textTheme.displaySmall),
                  const SizedBox(height: 10),
                  const Text('Connect an authorized Xtream Codes provider or an M3U playlist. Your credentials stay encrypted on this device.'),
                  const SizedBox(height: 28),
                  SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment(value: false, label: Text('Xtream Codes'), icon: Icon(Icons.dns_outlined)),
                      ButtonSegment(value: true, label: Text('M3U playlist'), icon: Icon(Icons.playlist_play)),
                    ],
                    selected: <bool>{_isM3u},
                    onSelectionChanged: (set) => setState(() => _isM3u = set.first),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Profile name'), validator: _required),
                  const SizedBox(height: 12),
                  if (_isM3u)
                    TextFormField(controller: _m3u, decoration: const InputDecoration(labelText: 'M3U playlist URL'), validator: _url)
                  else ...<Widget>[
                    TextFormField(controller: _server, decoration: const InputDecoration(labelText: 'Server URL'), validator: _url),
                    const SizedBox(height: 12),
                    TextFormField(controller: _username, decoration: const InputDecoration(labelText: 'Username'), validator: _required),
                    const SizedBox(height: 12),
                    TextFormField(controller: _password, decoration: const InputDecoration(labelText: 'Password'), obscureText: true, validator: _required),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(controller: _epg, decoration: const InputDecoration(labelText: 'EPG XMLTV URL (optional)')),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.login),
                      label: Text(_busy ? 'Connecting…' : 'Connect securely'),
                      onPressed: _busy ? null : _connect,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
  String? _url(String? value) => Uri.tryParse(value ?? '')?.hasScheme == true ? null : 'Enter a full URL';
}
