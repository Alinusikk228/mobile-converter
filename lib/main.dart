import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'currency_repository.dart';
import 'converter_state.dart';

const green = Color(0xff007552);
const forest = Color(0xff103f33);
const pale = Color(0xffd8f8e9);
const muted = Color(0xff46665c);

void main() => runApp(ConverterApp(client: http.Client()));

class ConverterApp extends StatelessWidget {
  final http.Client client;
  const ConverterApp({super.key, required this.client});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Конвертер валют',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: green),
      scaffoldBackgroundColor: const Color(0xffebfaf3),
    ),
    home: ConverterPage(client: client),
  );
}

class ConverterPage extends StatefulWidget {
  final http.Client client;
  const ConverterPage({super.key, required this.client});
  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  late final ConverterState state;
  final amount = TextEditingController(text: '100');

  @override
  void initState() {
    super.initState();
    state = ConverterState(CurrencyRepository(ApiClient(widget.client)));
    refresh();
  }

  @override
  void dispose() {
    amount.dispose();
    widget.client.close();
    super.dispose();
  }

  Future<void> refresh() async {
    final request = state.refresh();
    setState(() {});
    await request;
    if (mounted) setState(() {});
  }

  void convert() {
    FocusScope.of(context).unfocus();
    setState(() => state.convert(amount.text));
  }

  void showHistory() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          children: [
            const Text(
              'История конвертаций',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: forest,
              ),
            ),
            const SizedBox(height: 14),
            if (state.history.isEmpty)
              const Text('Здесь появятся последние расчёты.'),
            for (final item in state.history) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  item,
                  style: const TextStyle(fontSize: 16, color: forest),
                ),
              ),
              const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget currencyPicker(bool source) {
    final current = source ? state.from : state.to;
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: current,
        isExpanded: true,
        itemHeight: 66,
        icon: const Icon(Icons.keyboard_arrow_down, color: green),
        borderRadius: BorderRadius.circular(16),
        dropdownColor: Colors.white,
        items: [
          for (final code in currencies.keys)
            DropdownMenuItem(
              value: code,
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: pale,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontSize: 16,
                        color: green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      currencies[code]!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        color: forest,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        onChanged: (code) {
          if (code == null) return;
          setState(() {
            if (source) {
              state.from = code;
            } else {
              state.to = code;
            }
            state.result = null;
          });
        },
      ),
    );
  }

  Widget status() {
    if (state.loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.error != null) {
      return Column(
        children: [
          Text(
            state.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xffab2438)),
          ),
          TextButton.icon(
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Повторить'),
          ),
        ],
      );
    }
    final rates = state.rates!;
    final rate = rates
        .rate(state.from, state.to)
        .toStringAsFixed(6)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    final time = rates.updated;
    String two(int value) => value.toString().padLeft(2, '0');
    final date =
        '${two(time.day)}.${two(time.month)}.${time.year} в ${two(time.hour)}:${two(time.minute)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: forest,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Результат',
                style: TextStyle(color: Color(0xffa5eed0), fontSize: 15),
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  state.result ?? '— ${state.to}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '1 ${state.from} = $rate ${state.to}',
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                'Обновлено $date',
                style: const TextStyle(color: muted, fontSize: 13),
              ),
            ),
            IconButton(
              onPressed: refresh,
              tooltip: 'Обновить курсы',
              icon: const Icon(Icons.refresh, color: green),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Конвертер валют',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: showHistory,
                      tooltip: 'История',
                      icon: const Icon(Icons.history, color: green, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: forest,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Сумма',
                          suffixText: state.from,
                          errorText: state.inputError,
                          errorMaxLines: 2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: (_) => setState(() {
                          state.inputError = null;
                          state.result = null;
                        }),
                        onSubmitted: (_) {
                          if (state.rates != null) convert();
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text('Из', style: TextStyle(color: muted)),
                      currencyPicker(true),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          IconButton.filled(
                            onPressed: () => setState(state.swap),
                            style: IconButton.styleFrom(
                              backgroundColor: pale,
                              foregroundColor: green,
                            ),
                            tooltip: 'Поменять валюты местами',
                            icon: const Icon(Icons.swap_vert),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const Text('В', style: TextStyle(color: muted)),
                      currencyPicker(false),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: state.rates == null ? null : convert,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xff62e3ae),
                          foregroundColor: forest,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Конвертировать',
                          style: TextStyle(fontSize: 17),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                status(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
