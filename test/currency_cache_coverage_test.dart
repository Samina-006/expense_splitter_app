import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:expense_splitter_lab/data/currency_service.dart';
import 'package:expense_splitter_lab/data/repositories/currency_repository_impl.dart';
import 'package:expense_splitter_lab/domain/usecases/get_currency_rates.dart';
import 'package:expense_splitter_lab/domain/entities/currency_quote.dart';
import 'package:expense_splitter_lab/injection_container.dart';

void main() {
  test('Hive caches and restores actual serialized currency rates offline', () async {
    final directory = await Directory.systemTemp.createTemp('expense_rates_test_');
    Hive.init(directory.path);
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    final service = CurrencyService();
    expect(service.readSavedRates('PKR'), isNull);
    await Hive.openBox<String>(CurrencyService.boxName);
    final now = DateTime.now();
    final rates = CurrencyRates(baseCurrency: 'PKR', rates: {'PKR': 1, 'USD': 0.004},
      updatedAt: now, nextUpdate: now.add(const Duration(days: 1)));
    await service.saveRates(rates);
    await Hive.box<String>(CurrencyService.boxName).close();
    await Hive.openBox<String>(CurrencyService.boxName);
    final restored = service.readSavedRates('PKR')!;
    expect(restored.isCached, isTrue);
    expect(restored.convert(1000, 'USD'), 4);
    expect(restored.updatedAt, rates.updatedAt);
    expect(service.readSavedRates('USD'), isNull);
    await Hive.box<String>(CurrencyService.boxName).put('EUR', 'invalid json');
    expect(service.readSavedRates('EUR'), isNull);
    await Hive.box<String>(CurrencyService.boxName).put('GBP',
      Hive.box<String>(CurrencyService.boxName).get('PKR')!);
    expect(service.readSavedRates('GBP'), isNull);
    final useCase = GetCurrencyRates(CurrencyRepositoryImpl(service));
    final quote = await useCase.execute(' pkr ');
    expect(quote.baseCurrency, 'PKR');
    expect(quote.isCached, isTrue);
    expect(quote.convert(500, 'USD'), 2);
    expect(() => quote.rates['USD'] = 0, throwsUnsupportedError);
    expect(() => quote.getRate('EUR'), throwsException);
    expect(() => useCase.execute('bad-code'), throwsException);
    await expectLater(service.fetchRates('bad-code'), throwsException);
  });

  test('Currency domain rejects zero, negative and nonfinite rates', () {
    final time = DateTime.utc(2026);
    final quote = CurrencyQuote(baseCurrency: 'USD', rates: {
      'USD': 1, 'PKR': 280, 'EUR': 0, 'GBP': -1, 'AED': double.infinity,
    }, updatedAt: time, nextUpdate: time, isCached: false);
    expect(quote.convert(2, 'PKR'), 560);
    for (final code in ['EUR', 'GBP', 'AED', 'AAA']) {
      expect(() => quote.getRate(code), throwsException);
    }
  });

  test('Dependency injection resolves a single shared use case', () async {
    addTearDown(() => getIt.reset());
    configureDependencies();
    expect(getIt<GetCurrencyRates>(), same(getIt<GetCurrencyRates>()));
    expect(getIt<CurrencyService>(), same(getIt<CurrencyService>()));
    expect(getIt<GetCurrencyRates>().repository, isA<CurrencyRepositoryImpl>());
  });
}
