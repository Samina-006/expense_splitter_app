// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'currency_service.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CurrencyRates _$CurrencyRatesFromJson(Map<String, dynamic> json) =>
    _CurrencyRates(
      baseCurrency: json['baseCurrency'] as String,
      rates: (json['rates'] as Map<String, dynamic>).map(
        (k, e) => MapEntry(k, (e as num).toDouble()),
      ),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      nextUpdate: DateTime.parse(json['nextUpdate'] as String),
      isCached: json['isCached'] as bool? ?? false,
    );

Map<String, dynamic> _$CurrencyRatesToJson(_CurrencyRates instance) =>
    <String, dynamic>{
      'baseCurrency': instance.baseCurrency,
      'rates': instance.rates,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'nextUpdate': instance.nextUpdate.toIso8601String(),
      'isCached': instance.isCached,
    };
