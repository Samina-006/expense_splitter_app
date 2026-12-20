import 'package:flutter_test/flutter_test.dart';
import 'package:expense_splitter_lab/domain/entities/currency_quote.dart';
import 'package:expense_splitter_lab/domain/repositories/currency_repository.dart';
import 'package:expense_splitter_lab/domain/usecases/get_currency_rates.dart';
import 'package:expense_splitter_lab/data/currency_service.dart';
import 'package:expense_splitter_lab/injection_container.dart';

class FakeCurrencyRepository implements CurrencyRepository {
  String? requestedCurrency;
  bool? refreshed;

  @override
  Future<CurrencyQuote> fetchRates(
    String currency, {
    bool forceRefresh = false,
  }) async {
    requestedCurrency = currency;
    refreshed = forceRefresh;

    return CurrencyQuote(
      baseCurrency: currency,
      rates: {'PKR': 280.0},
      updatedAt: DateTime(2026, 12, 20),
      nextUpdate: DateTime(2026, 12, 21),
      isCached: false,
    );
  }
}

void main() {
  final quote = CurrencyQuote(
    baseCurrency: 'USD',
    rates: {'PKR': 280.0},
    updatedAt: DateTime(2026, 12, 20),
    nextUpdate: DateTime(2026, 12, 21),
    isCached: false,
  );

  test('Currency conversion calculates correct amount', () {
    expect(quote.convert(10, 'PKR'), 2800.0);
  });

  test('Currency quote returns correct rate', () {
    expect(quote.getRate('PKR'), 280.0);
  });

  test('Unavailable currency throws exception', () {
    expect(() => quote.getRate('XYZ'), throwsException);
  });

  test('Use case normalizes currency code', () async {
    final repository = FakeCurrencyRepository();
    final usecase = GetCurrencyRates(repository);

    await usecase.execute(' usd ');

    expect(repository.requestedCurrency, 'USD');
  });

  test('Use case rejects invalid currency code', () {
    final usecase =
        GetCurrencyRates(FakeCurrencyRepository());

    expect(() => usecase.execute('US'), throwsException);
  });

  test('Use case forwards refresh option', () async {
    final repository = FakeCurrencyRepository();
    final usecase = GetCurrencyRates(repository);

    await usecase.execute('USD', forceRefresh: true);

    expect(repository.refreshed, isTrue);
  });

  test('Freezed copyWith preserves original object', () {
    final original = CurrencyRates(
      baseCurrency: 'USD',
      rates: {'PKR': 280.0},
      updatedAt: DateTime(2026, 12, 20),
      nextUpdate: DateTime(2026, 12, 21),
    );

    final updated = original.copyWith(isCached: true);

    expect(original.isCached, isFalse);
    expect(updated.isCached, isTrue);
    expect(updated.rates, original.rates);
  });

  test('Freezed JSON serialization works correctly', () {
    final original = CurrencyRates(
      baseCurrency: 'USD',
      rates: {'PKR': 280.0},
      updatedAt: DateTime(2026, 12, 20),
      nextUpdate: DateTime(2026, 12, 21),
    );

    final restored =
        CurrencyRates.fromJson(original.toJson());

    expect(restored, original);
  });

  test('GetIt provides registered dependencies', () async {
    await getIt.reset();
    addTearDown(() => getIt.reset());

    configureDependencies();

    expect(getIt<CurrencyService>(), isA<CurrencyService>());
    expect(getIt<CurrencyRepository>(), isA<CurrencyRepository>());
    expect(getIt<GetCurrencyRates>(), isA<GetCurrencyRates>());
  });
}
