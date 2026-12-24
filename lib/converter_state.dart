import 'currency_repository.dart';

String money(double value) {
  final parts = value.toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'),
    (m) => '${m[0]} ',
  );
  return '$whole,${parts.last}';
}

class ConverterState {
  final CurrencyRepository repository;
  ConverterState(this.repository);

  String from = 'EUR';
  String to = 'RUB';
  Rates? rates;
  bool loading = false;
  String? error;
  String? inputError;
  String? result;
  final history = <String>[];

  Future<void> refresh() async {
    loading = true;
    error = null;
    rates = null;
    result = null;
    try {
      rates = await repository.load();
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Не удалось получить курсы. Попробуйте ещё раз.';
    } finally {
      loading = false;
    }
  }

  void swap() {
    final old = from;
    from = to;
    to = old;
    result = null;
  }

  void convert(String text) {
    result = null;
    inputError = null;
    final input = text.trim().replaceAll(',', '.');
    final amount = double.tryParse(input);
    if (input.isEmpty) {
      inputError = 'Введите сумму';
    } else if (amount == null ||
        !RegExp(r'^-?\d+(\.\d{1,2})?$').hasMatch(input)) {
      inputError = 'Введите число с точностью до сотых';
    } else if (amount <= 0) {
      inputError = 'Сумма должна быть больше нуля';
    } else if (amount >= 1e12) {
      inputError = 'Введите не более 12 цифр до запятой';
    } else if (rates != null) {
      final total = amount * rates!.rate(from, to);
      result = '${money(total)} $to';
      history.insert(0, '${money(amount)} $from → $result');
      if (history.length > 10) history.removeLast();
    }
  }
}
