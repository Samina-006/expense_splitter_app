import '../entities/currency_quote.dart';

abstract class CurrencyRepository {
  Future<CurrencyQuote> fetchRates(
    String currency, {
    bool forceRefresh = false,
  });
}
