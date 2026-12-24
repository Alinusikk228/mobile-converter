import 'dart:async';

import 'package:http/http.dart' as http;

import 'api_client.dart';

const currencies = {
  'EUR': 'Евро',
  'RUB': 'Российский рубль',
  'USD': 'Доллар США',
  'CNY': 'Китайский юань',
  'GBP': 'Фунт стерлингов',
  'KZT': 'Казахстанский тенге',
  'BYN': 'Белорусский рубль',
  'JPY': 'Японская иена',
  'TRY': 'Турецкая лира',
};

class Rates {
  final DateTime updated;
  final Map<String, double> rubles;
  Rates(this.updated, this.rubles);

  factory Rates.fromJson(Map<String, dynamic> data) {
    final values = data['Valute'];
    final date = DateTime.tryParse(data['Timestamp'].toString());
    if (values is! Map || date == null) throw const FormatException();
    final rates = {'RUB': 1.0};
    for (final code in currencies.keys) {
      if (code == 'RUB') continue;
      final item = values[code];
      if (item is! Map) throw const FormatException();
      final value = item['Value'];
      final nominal = item['Nominal'];
      if (value is! num ||
          nominal is! num ||
          value <= 0 ||
          nominal <= 0 ||
          !value.isFinite ||
          !nominal.isFinite) {
        throw const FormatException();
      }
      rates[code] = value / nominal;
    }
    return Rates(date.toLocal(), rates);
  }

  double rate(String from, String to) => rubles[from]! / rubles[to]!;
}

class CurrencyRepository {
  final ApiClient api;
  CurrencyRepository(this.api);

  Future<Rates> load() async {
    try {
      return Rates.fromJson(await api.getRates());
    } on TimeoutException {
      throw const FormatException('Сервер долго не отвечает');
    } on http.ClientException {
      throw const FormatException(
        'Не удалось загрузить курсы. Проверьте подключение к интернету.',
      );
    } on FormatException catch (e) {
      if (e.message.startsWith('Ошибка сервера')) rethrow;
      throw const FormatException('Сервис вернул некорректные данные');
    }
  }
}
