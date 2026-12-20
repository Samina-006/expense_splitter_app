class CurrencyQuote {
  final String baseCurrency;
  final Map<String, double> rates;
  final DateTime updatedAt;
  final DateTime nextUpdate;
  final bool isCached;

  const CurrencyQuote({
    required this.baseCurrency,
    required this.rates,
    required this.updatedAt,
    required this.nextUpdate,
    required this.isCached,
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
