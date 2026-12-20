import 'package:get_it/get_it.dart';

import 'data/currency_service.dart';
import 'data/repositories/currency_repository_impl.dart';
import 'domain/repositories/currency_repository.dart';
import 'domain/usecases/get_currency_rates.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  getIt.registerLazySingleton<CurrencyService>(
    () => CurrencyService(),
  );

  getIt.registerLazySingleton<CurrencyRepository>(
    () => CurrencyRepositoryImpl(
      getIt<CurrencyService>(),
    ),
  );

  getIt.registerLazySingleton<GetCurrencyRates>(
    () => GetCurrencyRates(
      getIt<CurrencyRepository>(),
    ),
  );
}
