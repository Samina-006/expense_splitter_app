// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'currency_service.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CurrencyRates {

 String get baseCurrency; Map<String, double> get rates; DateTime get updatedAt; DateTime get nextUpdate; bool get isCached;
/// Create a copy of CurrencyRates
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CurrencyRatesCopyWith<CurrencyRates> get copyWith => _$CurrencyRatesCopyWithImpl<CurrencyRates>(this as CurrencyRates, _$identity);

  /// Serializes this CurrencyRates to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CurrencyRates;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CurrencyRates&&(identical(other.baseCurrency, _this.baseCurrency) || other.baseCurrency == _this.baseCurrency)&&const DeepCollectionEquality().equals(other.rates, _this.rates)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.nextUpdate, _this.nextUpdate) || other.nextUpdate == _this.nextUpdate)&&(identical(other.isCached, _this.isCached) || other.isCached == _this.isCached));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CurrencyRates;
  return Object.hash(runtimeType,_this.baseCurrency,const DeepCollectionEquality().hash(_this.rates),_this.updatedAt,_this.nextUpdate,_this.isCached);
}

@override
String toString() {
  final _this = this as CurrencyRates;
  return 'CurrencyRates(baseCurrency: ${_this.baseCurrency}, rates: ${_this.rates}, updatedAt: ${_this.updatedAt}, nextUpdate: ${_this.nextUpdate}, isCached: ${_this.isCached})';
}


}

/// @nodoc
abstract mixin class $CurrencyRatesCopyWith<$Res>  {
  factory $CurrencyRatesCopyWith(CurrencyRates value, $Res Function(CurrencyRates) _then) = _$CurrencyRatesCopyWithImpl;
@useResult
$Res call({
 String baseCurrency, Map<String, double> rates, DateTime updatedAt, DateTime nextUpdate, bool isCached
});




}
/// @nodoc
class _$CurrencyRatesCopyWithImpl<$Res>
    implements $CurrencyRatesCopyWith<$Res> {
  _$CurrencyRatesCopyWithImpl(this._self, this._then);

  final CurrencyRates _self;
  final $Res Function(CurrencyRates) _then;

/// Create a copy of CurrencyRates
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? baseCurrency = null,Object? rates = null,Object? updatedAt = null,Object? nextUpdate = null,Object? isCached = null,}) {
  return _then(CurrencyRates(
baseCurrency: null == baseCurrency ? _self.baseCurrency : baseCurrency // ignore: cast_nullable_to_non_nullable
as String,rates: null == rates ? _self.rates : rates // ignore: cast_nullable_to_non_nullable
as Map<String, double>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,nextUpdate: null == nextUpdate ? _self.nextUpdate : nextUpdate // ignore: cast_nullable_to_non_nullable
as DateTime,isCached: null == isCached ? _self.isCached : isCached // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CurrencyRates].
extension CurrencyRatesPatterns on CurrencyRates {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CurrencyRates value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CurrencyRates() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CurrencyRates value)  $default,){
final _that = this;
switch (_that) {
case _CurrencyRates():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CurrencyRates value)?  $default,){
final _that = this;
switch (_that) {
case _CurrencyRates() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String baseCurrency,  Map<String, double> rates,  DateTime updatedAt,  DateTime nextUpdate,  bool isCached)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CurrencyRates() when $default != null:
return $default(_that.baseCurrency,_that.rates,_that.updatedAt,_that.nextUpdate,_that.isCached);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String baseCurrency,  Map<String, double> rates,  DateTime updatedAt,  DateTime nextUpdate,  bool isCached)  $default,) {final _that = this;
switch (_that) {
case _CurrencyRates():
return $default(_that.baseCurrency,_that.rates,_that.updatedAt,_that.nextUpdate,_that.isCached);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String baseCurrency,  Map<String, double> rates,  DateTime updatedAt,  DateTime nextUpdate,  bool isCached)?  $default,) {final _that = this;
switch (_that) {
case _CurrencyRates() when $default != null:
return $default(_that.baseCurrency,_that.rates,_that.updatedAt,_that.nextUpdate,_that.isCached);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CurrencyRates extends CurrencyRates {
  const _CurrencyRates({required this.baseCurrency, required  Map<String, double> rates, required this.updatedAt, required this.nextUpdate, this.isCached = false}): _rates = rates,super._();
  factory _CurrencyRates.fromJson(Map<String, dynamic> json) => _$CurrencyRatesFromJson(json);

@override final  String baseCurrency;
 final  Map<String, double> _rates;
@override Map<String, double> get rates {
  if (_rates is EqualUnmodifiableMapView) return _rates;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_rates);
}

@override final  DateTime updatedAt;
@override final  DateTime nextUpdate;
@override@JsonKey() final  bool isCached;

/// Create a copy of CurrencyRates
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CurrencyRatesCopyWith<_CurrencyRates> get copyWith => __$CurrencyRatesCopyWithImpl<_CurrencyRates>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CurrencyRatesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CurrencyRates&&(identical(other.baseCurrency, baseCurrency) || other.baseCurrency == baseCurrency)&&const DeepCollectionEquality().equals(other.rates, _rates)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.nextUpdate, nextUpdate) || other.nextUpdate == nextUpdate)&&(identical(other.isCached, isCached) || other.isCached == isCached));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,baseCurrency,const DeepCollectionEquality().hash(_rates),updatedAt,nextUpdate,isCached);
}

@override
String toString() {
    return 'CurrencyRates(baseCurrency: $baseCurrency, rates: $rates, updatedAt: $updatedAt, nextUpdate: $nextUpdate, isCached: $isCached)';
}


}

/// @nodoc
abstract mixin class _$CurrencyRatesCopyWith<$Res> implements $CurrencyRatesCopyWith<$Res> {
  factory _$CurrencyRatesCopyWith(_CurrencyRates value, $Res Function(_CurrencyRates) _then) = __$CurrencyRatesCopyWithImpl;
@override @useResult
$Res call({
 String baseCurrency, Map<String, double> rates, DateTime updatedAt, DateTime nextUpdate, bool isCached
});




}
/// @nodoc
class __$CurrencyRatesCopyWithImpl<$Res>
    implements _$CurrencyRatesCopyWith<$Res> {
  __$CurrencyRatesCopyWithImpl(this._self, this._then);

  final _CurrencyRates _self;
  final $Res Function(_CurrencyRates) _then;

/// Create a copy of CurrencyRates
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? baseCurrency = null,Object? rates = null,Object? updatedAt = null,Object? nextUpdate = null,Object? isCached = null,}) {
  return _then(_CurrencyRates(
baseCurrency: null == baseCurrency ? _self.baseCurrency : baseCurrency // ignore: cast_nullable_to_non_nullable
as String,rates: null == rates ? _self._rates : rates // ignore: cast_nullable_to_non_nullable
as Map<String, double>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,nextUpdate: null == nextUpdate ? _self.nextUpdate : nextUpdate // ignore: cast_nullable_to_non_nullable
as DateTime,isCached: null == isCached ? _self.isCached : isCached // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
