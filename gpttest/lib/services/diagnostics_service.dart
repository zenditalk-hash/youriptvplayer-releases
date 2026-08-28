import 'package:shared_preferences/shared_preferences.dart';

class DiagnosticEvent {
  const DiagnosticEvent({required this.at, required this.level, required this.message});
  final DateTime at;
  final String level;
  final String message;

  @override
  String toString() => '${at.toIso8601String()} [$level] $message';
}

class DiagnosticsService {
  DiagnosticsService._();
  static final instance = DiagnosticsService._();
  static const _key = 'playback_diagnostics_v1';
  final List<DiagnosticEvent> _events = <DiagnosticEvent>[];

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    for (final entry in prefs.getStringList(_key) ?? <String>[]) {
      _events.add(DiagnosticEvent(at: DateTime.now(), level: 'previous', message: entry));
    }
  }

  List<DiagnosticEvent> get events => List.unmodifiable(_events);

  Future<void> info(String message) => _record('info', message);
  Future<void> error(String message) => _record('error', message);

  Future<void> _record(String level, String rawMessage) async {
    final message = _redact(rawMessage);
    _events.add(DiagnosticEvent(at: DateTime.now(), level: level, message: message));
    if (_events.length > 300) _events.removeRange(0, _events.length - 300);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _events.map((e) => e.toString()).toList());
  }

  String _redact(String value) => value
      .replaceAll(RegExp(r'(password|token|username)=([^&\s]+)', caseSensitive: false), r'$1=***')
      .replaceAll(RegExp(r'//[^/@:]+:[^/@]+@'), '//***:***@');
}
