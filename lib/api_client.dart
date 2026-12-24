import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  final http.Client client;
  ApiClient(this.client);

  Future<Map<String, dynamic>> getRates() async {
    final url = Uri.https('www.cbr-xml-daily.ru', '/daily_json.js', {
      't': DateTime.now().millisecondsSinceEpoch.toString(),
    });
    final response = await client.get(url).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw FormatException('Ошибка сервера (${response.statusCode})');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data;
  }
}
