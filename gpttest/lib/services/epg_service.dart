import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

import '../core/models.dart';

class EpgService {
  EpgService({Dio? client}) : _client = client ?? Dio();
  final Dio _client;

  Future<Map<String, List<Programme>>> fetch(Uri url) async {
    final response = await _client.getUri<String>(url);
    final document = XmlDocument.parse(response.data ?? '');
    final result = <String, List<Programme>>{};
    for (final item in document.findAllElements('programme')) {
      final channel = item.getAttribute('channel');
      final title = item.getElement('title')?.innerText.trim();
      final start = _parseTime(item.getAttribute('start'));
      final stop = _parseTime(item.getAttribute('stop'));
      if (channel != null && title != null && start != null && stop != null) {
        result.putIfAbsent(channel, () => <Programme>[]).add(Programme(title: title, startsAt: start, endsAt: stop));
      }
    }
    return result;
  }

  DateTime? _parseTime(String? raw) {
    if (raw == null || raw.length < 14) return null;
    final digits = raw.substring(0, 14);
    return DateTime.tryParse('${digits.substring(0, 4)}-${digits.substring(4, 6)}-${digits.substring(6, 8)}T${digits.substring(8, 10)}:${digits.substring(10, 12)}:${digits.substring(12, 14)}Z')?.toLocal();
  }
}
