import 'dart:async';
import 'dart:convert';

import 'package:currency_converter/main.dart';
import 'package:currency_converter/api_client.dart';
import 'package:currency_converter/converter_state.dart';
import 'package:currency_converter/currency_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

http.Response success() => http.Response(
  jsonEncode({
    'Timestamp': '2026-12-24T17:00:00+03:00',
    'Valute': {
      for (final code in currencies.keys)
        code: {
          'Value': code == 'EUR' ? 108 : 20,
          'Nominal': code == 'KZT' ? 100 : 1,
        },
    },
  }),
  200,
);

ConverterState create(MockClientHandler handler) =>
    ConverterState(CurrencyRepository(ApiClient(MockClient(handler))));

void main() {
  test('100 EUR в RUB, смена направления и номинал', () async {
    final state = create((_) async => success());
    await state.refresh();
    state.convert('100');
    expect(state.result, '10 800,00 RUB');
    state.swap();
    expect(state.result, isNull);
    state.convert('10800');
    expect(state.result, '100,00 EUR');
    state.to = 'KZT';
    state.convert('1,50');
    expect(state.result, '7,50 KZT');
    expect(state.history.length, 3);
    expect(state.history.first, contains('KZT'));
  });
  for (final input in [
    '',
    '   ',
    '-2',
    '0',
    'abc',
    '2.3.4',
    '1,234',
    'NaN',
    '1e3',
  ]) {
    test('Проверка ввода «$input»', () async {
      final state = create((_) async => success());
      await state.refresh();
      state.convert(input);
      expect(state.inputError, isNotNull);
      expect(state.result, isNull);
      expect(state.history, isEmpty);
    });
  }
  test('Последние 10 конвертаций', () async {
    final state = create((_) async => success());
    await state.refresh();
    for (int i = 1; i <= 12; i++) {
      state.convert('$i');
    }
    expect(state.history.length, 10);
    expect(state.history.last, startsWith('3,00 EUR'));
  });
  final errors = <String, MockClientHandler>{
    'интернет': (_) async => throw http.ClientException('offline'),
    '503': (_) async => http.Response('', 503),
    'долго': (_) async => throw TimeoutException('timeout'),
    'некорректные': (_) async => http.Response('{}', 200),
  };
  errors.forEach((message, handler) {
    test(message, () async {
      final state = create(handler);
      await state.refresh();
      expect(state.loading, isFalse);
      expect(state.error, contains(message));
      expect(state.rates, isNull);
    });
  });
  testWidgets('Загрузка, ошибка сервера и повторный запрос', (tester) async {
    int requests = 0;
    await tester.pumpWidget(
      ConverterApp(
        client: MockClient(
          (_) async => requests++ == 0 ? http.Response('', 503) : success(),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('1 EUR = 108 RUB'), findsOneWidget);
  });
  for (final size in const [
    Size(320, 480),
    Size(390, 844),
    Size(720, 360),
    Size(1280, 720),
  ]) {
    testWidgets('Интерфейс $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ConverterApp(client: MockClient((_) async => success())),
      );
      await tester.pumpAndSettle();
      final button = find.text('Конвертировать');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('10 800,00 RUB'), findsOneWidget);
      final swap = find.byTooltip('Поменять валюты местами');
      await tester.ensureVisible(swap);
      await tester.pumpAndSettle();
      await tester.tap(swap);
      await tester.pumpAndSettle();
      expect(find.text('1 RUB = 0,009259 EUR'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
