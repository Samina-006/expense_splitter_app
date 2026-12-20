import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_splitter_lab/domain/entities/currency_quote.dart';
import 'package:expense_splitter_lab/domain/repositories/currency_repository.dart';
import 'package:expense_splitter_lab/domain/usecases/get_currency_rates.dart';
import 'package:expense_splitter_lab/injection_container.dart';
import 'package:expense_splitter_lab/presentation/screens/currency_converter_screen.dart';

class FixedCurrencyRepository implements CurrencyRepository {
  bool fail = false;
  bool refreshed = false;
  @override
  Future<CurrencyQuote> fetchRates(String currency, {bool forceRefresh = false}) async {
    refreshed = forceRefresh;
    if (fail) throw Exception('Test network failure');
    return CurrencyQuote(baseCurrency: currency,
      rates: {'PKR': 1, 'USD': .004, 'EUR': .003, 'GBP': .002, 'AED': .014, 'SAR': .015},
      updatedAt: DateTime.utc(2026), nextUpdate: DateTime.utc(2027), isCached: true);
  }
}

void main() {
  testWidgets('Currency screen converts amount and handles refresh failures', (t) async {
    final repo = FixedCurrencyRepository();
    getIt.registerSingleton<GetCurrencyRates>(GetCurrencyRates(repo));
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(650, 2400);
    addTearDown(() async {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      await getIt.reset();
    });
    await t.pumpWidget(const MaterialApp(home: CurrencyConverterScreen()));
    await t.pumpAndSettle();
    expect(find.text('USD 4.00'), findsOneWidget);
    expect(find.textContaining('Saved rates (may be outdated)'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '500');
    await t.pumpAndSettle();
    expect(find.text('USD 2.00'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '');
    await t.pumpAndSettle();
    expect(find.text('Enter a valid amount to convert.'), findsOneWidget);
    repo.fail = true;
    await t.tap(find.byTooltip('Refresh exchange rates'));
    await t.pumpAndSettle();
    expect(repo.refreshed, isTrue);
    expect(find.text('Retry'), findsOneWidget);
    repo.fail = false;
    await t.ensureVisible(find.text('Retry'));
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);
  });
}
