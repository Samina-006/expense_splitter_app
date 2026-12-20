
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/currency_quote.dart';
import '../../domain/usecases/get_currency_rates.dart';
import '../../injection_container.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';

class CurrencyConverterScreen extends StatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  State<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState
    extends State<CurrencyConverterScreen> {

  final getCurrencyRates = getIt<GetCurrencyRates>();

  final amountController =
      TextEditingController(text: '1000');

  String fromCurrency = 'PKR';
  String toCurrency = 'USD';

CurrencyQuote? currencyRates;

  bool loading = true;

  String? error;

  int requestId = 0;

  // ================= SUPPORTED CURRENCIES =================

  static const currencies = <String, String>{
    'PKR': 'Pakistani Rupee',
    'USD': 'US Dollar',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'AED': 'UAE Dirham',
    'SAR': 'Saudi Riyal',
    'CAD': 'Canadian Dollar',
    'AUD': 'Australian Dollar',
    'TRY': 'Turkish Lira',
    'CNY': 'Chinese Yuan',
  };

  static const flags = <String, String>{
    'PKR': '🇵🇰',
    'USD': '🇺🇸',
    'EUR': '🇪🇺',
    'GBP': '🇬🇧',
    'AED': '🇦🇪',
    'SAR': '🇸🇦',
    'CAD': '🇨🇦',
    'AUD': '🇦🇺',
    'TRY': '🇹🇷',
    'CNY': '🇨🇳',
  };

  // ================= INITIALIZATION =================

  @override
  void initState() {
    super.initState();
    loadRates();
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  // ================= LOAD EXCHANGE RATES =================

  Future<void> loadRates({
    bool forceRefresh = false,
  }) async {
    final currentRequest = ++requestId;

    final requestedCurrency = fromCurrency;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await getCurrencyRates.execute(
  requestedCurrency,
  forceRefresh: forceRefresh,
);

      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        currencyRates = result;
        loading = false;
      });

    } catch (_) {
      if (!mounted ||
          currentRequest != requestId) {
        return;
      }

      setState(() {
        loading = false;

        error =
            'Unable to load exchange rates. '
            'Check your internet connection '
            'and try again.';
      });
    }
  }

  // ================= CALCULATIONS =================

  double? get enteredAmount {
    final text = amountController.text.trim();

    final amount = double.tryParse(text);

    if (amount == null ||
        !amount.isFinite ||
        amount < 0 ||
        amount > 1000000000000) {
      return null;
    }

    return amount;
  }

  double? get exchangeRate {
    if (currencyRates?.baseCurrency !=
        fromCurrency) {
      return null;
    }

    return currencyRates?.rates[toCurrency];
  }

  double? get convertedAmount {
    final amount = enteredAmount;
    final rate = exchangeRate;

    if (amount == null || rate == null) {
      return null;
    }

    final result = amount * rate;

    return result.isFinite ? result : null;
  }

  String money(double value) {
    return value.toStringAsFixed(2);
  }

  String currencyName(String code) {
    return currencies[code] ?? code;
  }

  String currencyFlag(String code) {
    return flags[code] ?? '';
  }

  String formatDate(DateTime date) {
    final local = date.toLocal();

    final day =
        local.day.toString().padLeft(2, '0');

    final month =
        local.month.toString().padLeft(2, '0');

    final hour =
        local.hour.toString().padLeft(2, '0');

    final minute =
        local.minute.toString().padLeft(2, '0');

    return '$day/$month/${local.year} '
        'at $hour:$minute';
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // ================= SWAP CURRENCIES =================

  void swapCurrencies() {
    setState(() {
      final previous = fromCurrency;

      fromCurrency = toCurrency;

      toCurrency = previous;
    });

    loadRates();
  }

  // ================= COPY RESULT =================

  Future<void> copyResult() async {
    final result = convertedAmount;

    if (result == null ||
        loading ||
        error != null) {
      return;
    }

    try {
      await Clipboard.setData(
        ClipboardData(
          text: '$toCurrency ${money(result)}',
        ),
      );

      if (!mounted) return;

      message('Converted amount copied');

    } catch (_) {
      if (!mounted) return;

      message('Unable to copy amount');
    }
  }

  // ================= API ATTRIBUTION =================

  Future<void> openSource() async {
    try {
      final opened = await launchUrl(
        Uri.parse(
          'https://www.exchangerate-api.com/',
        ),

        mode: LaunchMode.externalApplication,
      );

      if (!mounted) return;

      if (!opened) {
        message('Unable to open rate source');
      }

    } catch (_) {
      if (!mounted) return;

      message('Unable to open rate source');
    }
  }

  // ================= CURRENCY SELECTOR =================

  Widget currencySelector({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,

      isExpanded: true,

      decoration: InputDecoration(
        labelText: label,

        filled: true,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      selectedItemBuilder: (context) {
        return currencies.keys.map((code) {
          return Align(
            alignment: Alignment.centerLeft,

            child: Text(
              '${currencyFlag(code)} $code',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }).toList();
      },

      items: currencies.entries.map((entry) {
        return DropdownMenuItem<String>(
          value: entry.key,

          child: Text(
            '${currencyFlag(entry.key)} '
            '${entry.key} - ${entry.value}',

            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),

      onChanged: (newValue) {
        if (newValue != null) {
          onChanged(newValue);
        }
      },
    );
  }

  // ================= OVERVIEW CARD =================

  Widget overviewCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF12365B),
            Color(0xFF245B91),
          ],

          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(24),
      ),

      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.currency_exchange,
            color: Colors.white,
            size: 38,
          ),

          SizedBox(height: 12),

          Text(
            'Currency Converter',

            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Convert international currencies using '
            'the latest available exchange rates.',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ================= CONVERSION RESULT =================

  Widget resultCard() {
    final result = convertedAmount;
    final rate = exchangeRate;

    final colors =
        Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: colors.primaryContainer,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            'Converted Amount',

            style: TextStyle(
              color: colors.onPrimaryContainer,
            ),
          ),

          const SizedBox(height: 12),

          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),

                child: CircularProgressIndicator(),
              ),
            )

          else if (error != null)
            Column(
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 40,
                  color: colors.error,
                ),

                const SizedBox(height: 12),

                Text(
                  error!,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: () => loadRates(
                    forceRefresh: true,
                  ),

                  icon: const Icon(Icons.refresh),

                  label: const Text('Retry'),
                ),
              ],
            )

          else if (result == null)
            const Text(
              'Enter a valid amount to convert.',
            )

          else ...[
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    '$toCurrency ${money(result)}',

                    style: TextStyle(
                      color: colors.onPrimaryContainer,

                      fontSize: 30,

                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Copy converted amount',

                  onPressed: copyResult,

                  icon: const Icon(
                    Icons.copy_outlined,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            Text(
              currencyName(toCurrency),

              style: TextStyle(
                color: colors.onPrimaryContainer,
              ),
            ),

            const Divider(height: 30),

            if (rate != null)
              Text(
                '1 $fromCurrency = '
                '${rate.toStringAsFixed(6)} '
                '$toCurrency',

                style: TextStyle(
                  color: colors.onPrimaryContainer,

                  fontWeight: FontWeight.w600,
                ),
              ),

            if (rate != null && rate > 0) ...[
              const SizedBox(height: 8),

              Text(
                '1 $toCurrency = '
                '${(1 / rate).toStringAsFixed(6)} '
                '$fromCurrency',
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ================= POPULAR EXCHANGE RATES =================

  Widget popularRateCard(String currency) {
    final rate = currencyRates?.rates[currency];

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Text(
            currencyFlag(currency),
            style: const TextStyle(fontSize: 21),
          ),
        ),

        title: Text(currency),

        subtitle: Text(
          currencyName(currency),
        ),

        trailing: Text(
          rate == null
              ? 'Unavailable'
              : rate.toStringAsFixed(4),

          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        onTap: () {
          setState(() {
            toCurrency = currency;
          });
        },
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).colorScheme;

    final validRates =
        currencyRates?.baseCurrency ==
            fromCurrency;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Currency Converter',
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh exchange rates',

            onPressed: loading
                ? null
                : () => loadRates(
                      forceRefresh: true,
                    ),

            icon: const Icon(
              Icons.refresh,
            ),
          ),
        ],
      ),

      body: ScreenBody(
        children: [
          overviewCard(),

          const SizedBox(height: 20),

          // ================= AMOUNT INPUT =================

          const SectionTitle(
            title: 'Enter Amount',
          ),

          TextField(
            controller: amountController,

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            decoration: InputDecoration(
              labelText: 'Amount',

              prefixText: '$fromCurrency ',

              prefixIcon: const Icon(
                Icons.payments_outlined,
              ),

              errorText: enteredAmount == null
                  ? 'Enter a valid amount'
                  : null,

              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(16),
              ),
            ),

            onChanged: (_) {
              setState(() {});
            },
          ),

          const SizedBox(height: 12),

          // ================= QUICK AMOUNTS =================

          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              for (final value in [
                100,
                500,
                1000,
                5000,
              ])
                ActionChip(
                  label: Text('$value'),

                  onPressed: () {
                    setState(() {
                      amountController.text =
                          '$value';
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 20),

          // ================= SELECT CURRENCIES =================

          const SectionTitle(
            title: 'Select Currencies',
          ),

          currencySelector(
            label: 'From',

            value: fromCurrency,

            onChanged: (value) {
              setState(() {
                fromCurrency = value;
              });

              loadRates();
            },
          ),

          const SizedBox(height: 10),

          Center(
            child: IconButton.filledTonal(
              tooltip: 'Swap currencies',

              onPressed: swapCurrencies,

              icon: const Icon(
                Icons.swap_vert,
                size: 28,
              ),
            ),
          ),

          const SizedBox(height: 10),

          currencySelector(
            label: 'To',

            value: toCurrency,

            onChanged: (value) {
              setState(() {
                toCurrency = value;
              });
            },
          ),

          const SizedBox(height: 20),

          // ================= RESULT =================

          resultCard(),

          const SizedBox(height: 12),

          if (validRates &&
              !loading &&
              error == null)
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: Color(0xFF16A34A),
                ),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    "${currencyRates!.isCached ? 'Saved rates (may be outdated): ' : 'Rates updated: '}"
'${formatDate(currencyRates!.updatedAt)}',

                    style: TextStyle(
                      fontSize: 12,

                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),

          const SizedBox(height: 24),

          // ================= POPULAR CURRENCIES =================

          if (validRates &&
              !loading &&
              error == null) ...[
            const SectionTitle(
              title: 'Popular Exchange Rates',
            ),

            Text(
              'Equivalent of 1 $fromCurrency',

              style: Theme.of(context)
                  .textTheme.bodySmall,
            ),

            const SizedBox(height: 12),

            for (final currency in [
              'PKR',
              'USD',
              'EUR',
              'GBP',
              'AED',
              'SAR',
            ])
              if (currency != fromCurrency)
                popularRateCard(currency),

            const SizedBox(height: 16),
          ],

          // ================= INFORMATION =================

          const AppCard(
            title: 'Exchange Rate Information',

            subtitle:
                'Rates are indicative and normally updated '
                'daily. Actual bank and wallet exchange rates '
                'may differ due to fees and charges. '
                'Conversions do not modify your expenses '
                'or outstanding balances.',

            icon: Icons.info_outline,
          ),

          const SizedBox(height: 12),

          Center(
            child: TextButton.icon(
              onPressed: openSource,

              icon: const Icon(
                Icons.open_in_new,
                size: 16,
              ),

              label: const Text(
                'Rates By Exchange Rate API',
              ),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
