
import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyRates {
  final String baseCurrency;
  final Map<String, double> rates;
  final DateTime updatedAt;
  final DateTime nextUpdate;

  const CurrencyRates({
    required this.baseCurrency,
    required this.rates,
    required this.updatedAt,
    required this.nextUpdate,
  });

  double getRate(String currency) {
    final rate = rates[currency];

    if (rate == null || !rate.isFinite || rate <= 0) {
      throw Exception('Exchange rate is unavailable');
    }

    return rate;
  }

  double convert(double amount, String currency) {
    return amount * getRate(currency);
  }
}

class CurrencyService {
  static const String baseUrl =
      'https://open.er-api.com/v6/latest';

  static final Map<String, CurrencyRates> _cache = {};

  Future<CurrencyRates> fetchRates(
    String currency, {
    bool forceRefresh = false,
  }) async {
    final code = currency.trim().toUpperCase();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      throw Exception('Invalid currency code');
    }

    // Reuse cached rates until the API's next update.
    final cached = _cache[code];

    if (!forceRefresh &&
        cached != null &&
        DateTime.now().isBefore(cached.nextUpdate)) {
      return cached;
    }

    final url = Uri.parse('$baseUrl/$code');

    final response = await http
        .get(url)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 429) {
      throw Exception(
        'Too many requests. Please try again later.',
      );
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Unable to retrieve exchange rates.',
      );
    }

    final data = jsonDecode(response.body)
        as Map<String, dynamic>;

    if (data['result'] != 'success') {
      throw Exception('Currency API request failed');
    }

    if (data['base_code'] != code) {
      throw Exception('Unexpected base currency');
    }

    final rawRates =
        data['rates'] as Map<String, dynamic>;

    final rates = <String, double>{};

    for (final entry in rawRates.entries) {
      if (entry.value is num) {
        final rate = (entry.value as num).toDouble();

        if (rate.isFinite && rate > 0) {
          rates[entry.key] = rate;
        }
      }
    }

    rates[code] = 1.0;

    final result = CurrencyRates(
      baseCurrency: code,

      rates: Map.unmodifiable(rates),

      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (data['time_last_update_unix'] as num)
                .toInt() *
            1000,
        isUtc: true,
      ),

      nextUpdate: DateTime.fromMillisecondsSinceEpoch(
        (data['time_next_update_unix'] as num)
                .toInt() *
            1000,
        isUtc: true,
      ),
    );

    _cache[code] = result;

    return result;
  }
}
