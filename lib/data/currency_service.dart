
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'currency_service.freezed.dart';
part 'currency_service.g.dart';

@freezed
abstract class CurrencyRates with _$CurrencyRates {
  const CurrencyRates._();

  const factory CurrencyRates({
    required String baseCurrency,
    required Map<String, double> rates,
    required DateTime updatedAt,
    required DateTime nextUpdate,
    @Default(false) bool isCached,
  }) = _CurrencyRates;

  factory CurrencyRates.fromJson(Map<String, dynamic> json) =>
      _$CurrencyRatesFromJson(json);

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

  static const String boxName = 'currency_rates';

  static final Map<String, CurrencyRates> _cache = {};

  CurrencyRates? readSavedRates(String currency) {
    try {
      if (!Hive.isBoxOpen(boxName)) return null;

      final saved = Hive.box<String>(boxName).get(currency);

      if (saved == null) return null;

      final result = CurrencyRates.fromJson(
        jsonDecode(saved) as Map<String, dynamic>,
      );

      if (result.baseCurrency != currency) return null;

      return result.copyWith(isCached: true);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveRates(CurrencyRates result) async {
    try {
      if (!Hive.isBoxOpen(boxName)) return;

      await Hive.box<String>(boxName).put(
        result.baseCurrency,
        jsonEncode(result.toJson()),
      );
    } catch (_) {
      // Keep online conversion working if local storage fails.
    }
  }

  Future<CurrencyRates> fetchRates(
    String currency, {
    bool forceRefresh = false,
  }) async {
    final code = currency.trim().toUpperCase();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      throw Exception('Invalid currency code');
    }

    final cached = _cache[code] ?? readSavedRates(code);

    if (!forceRefresh &&
        cached != null &&
        DateTime.now().isBefore(cached.nextUpdate)) {
      return cached.copyWith(isCached: true);
    }

    try {
      final url = Uri.parse('$baseUrl/$code');

      final response = await http
          .get(url)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 429) {
        throw Exception('Too many requests. Try again later.');
      }

      if (response.statusCode != 200) {
        throw Exception('Unable to retrieve exchange rates.');
      }

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (data['result'] != 'success') {
        throw Exception('Currency API request failed');
      }

      if (data['base_code'] != code) {
        throw Exception('Unexpected base currency');
      }

      final rawRates = data['rates'] as Map<String, dynamic>;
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

      final result = CurrencyRates.fromJson({
        'baseCurrency': code,
        'rates': rates,
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(
          (data['time_last_update_unix'] as num).toInt() * 1000,
          isUtc: true,
        ).toIso8601String(),
        'nextUpdate': DateTime.fromMillisecondsSinceEpoch(
          (data['time_next_update_unix'] as num).toInt() * 1000,
          isUtc: true,
        ).toIso8601String(),
        'isCached': false,
      });

      _cache[code] = result;

      await saveRates(result);

      return result;
    } catch (_) {
      if (cached != null) {
        return cached.copyWith(isCached: true);
      }

      rethrow;
    }
  }
}
