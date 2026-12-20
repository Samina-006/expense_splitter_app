import '../../domain/entities/currency_quote.dart';
import '../../domain/repositories/currency_repository.dart';
import '../currency_service.dart';

class CurrencyRepositoryImpl implements CurrencyRepository {
  final CurrencyService service;

  CurrencyRepositoryImpl(this.service);

  @override
  Future<CurrencyQuote> fetchRates(
    String currency, {
    bool forceRefresh = false,
  }) async {
    final result = await service.fetchRates(
      currency,
      forceRefresh: forceRefresh,
    );

    return CurrencyQuote(
      baseCurrency: result.baseCurrency,
      rates: Map.unmodifiable(result.rates),
      updatedAt: result.updatedAt,
      nextUpdate: result.nextUpdate,
      isCached: result.isCached,
    );
  }
}
