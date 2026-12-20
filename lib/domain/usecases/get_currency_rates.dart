import '../entities/currency_quote.dart';
import '../repositories/currency_repository.dart';

class GetCurrencyRates {
  final CurrencyRepository repository;

  GetCurrencyRates(this.repository);

  Future<CurrencyQuote> execute(
    String currency, {
    bool forceRefresh = false,
  }) {
    final code = currency.trim().toUpperCase();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      throw Exception('Invalid currency code');
    }

    return repository.fetchRates(
      code,
      forceRefresh: forceRefresh,
    );
  }
}
