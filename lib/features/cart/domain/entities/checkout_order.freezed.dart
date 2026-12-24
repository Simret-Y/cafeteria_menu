// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'checkout_order.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CheckoutOrder {

 String get orderId; String get userId; String? get customerName; String? get phoneNumber; String? get pickupNote; PaymentMethod? get paymentMethod; List<OrderLineItem> get items; double get totalPrice; String get status; int get estimatedWaitMinutes; String get pickupToken; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of CheckoutOrder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckoutOrderCopyWith<CheckoutOrder> get copyWith => _$CheckoutOrderCopyWithImpl<CheckoutOrder>(this as CheckoutOrder, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CheckoutOrder;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckoutOrder&&(identical(other.orderId, _this.orderId) || other.orderId == _this.orderId)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.phoneNumber, _this.phoneNumber) || other.phoneNumber == _this.phoneNumber)&&(identical(other.pickupNote, _this.pickupNote) || other.pickupNote == _this.pickupNote)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.totalPrice, _this.totalPrice) || other.totalPrice == _this.totalPrice)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.estimatedWaitMinutes, _this.estimatedWaitMinutes) || other.estimatedWaitMinutes == _this.estimatedWaitMinutes)&&(identical(other.pickupToken, _this.pickupToken) || other.pickupToken == _this.pickupToken)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}


@override
int get hashCode {
  final _this = this as CheckoutOrder;
  return Object.hash(runtimeType,_this.orderId,_this.userId,_this.customerName,_this.phoneNumber,_this.pickupNote,_this.paymentMethod,const DeepCollectionEquality().hash(_this.items),_this.totalPrice,_this.status,_this.estimatedWaitMinutes,_this.pickupToken,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as CheckoutOrder;
  return 'CheckoutOrder(orderId: ${_this.orderId}, userId: ${_this.userId}, customerName: ${_this.customerName}, phoneNumber: ${_this.phoneNumber}, pickupNote: ${_this.pickupNote}, paymentMethod: ${_this.paymentMethod}, items: ${_this.items}, totalPrice: ${_this.totalPrice}, status: ${_this.status}, estimatedWaitMinutes: ${_this.estimatedWaitMinutes}, pickupToken: ${_this.pickupToken}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $CheckoutOrderCopyWith<$Res>  {
  factory $CheckoutOrderCopyWith(CheckoutOrder value, $Res Function(CheckoutOrder) _then) = _$CheckoutOrderCopyWithImpl;
@useResult
$Res call({
 String orderId, String userId, String? customerName, String? phoneNumber, String? pickupNote, PaymentMethod? paymentMethod, List<OrderLineItem> items, double totalPrice, String status, int estimatedWaitMinutes, String pickupToken, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$CheckoutOrderCopyWithImpl<$Res>
    implements $CheckoutOrderCopyWith<$Res> {
  _$CheckoutOrderCopyWithImpl(this._self, this._then);

  final CheckoutOrder _self;
  final $Res Function(CheckoutOrder) _then;

/// Create a copy of CheckoutOrder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? orderId = null,Object? userId = null,Object? customerName = freezed,Object? phoneNumber = freezed,Object? pickupNote = freezed,Object? paymentMethod = freezed,Object? items = null,Object? totalPrice = null,Object? status = null,Object? estimatedWaitMinutes = null,Object? pickupToken = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(CheckoutOrder(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,customerName: freezed == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,pickupNote: freezed == pickupNote ? _self.pickupNote : pickupNote // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<OrderLineItem>,totalPrice: null == totalPrice ? _self.totalPrice : totalPrice // ignore: cast_nullable_to_non_nullable
as double,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,estimatedWaitMinutes: null == estimatedWaitMinutes ? _self.estimatedWaitMinutes : estimatedWaitMinutes // ignore: cast_nullable_to_non_nullable
as int,pickupToken: null == pickupToken ? _self.pickupToken : pickupToken // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [CheckoutOrder].
extension CheckoutOrderPatterns on CheckoutOrder {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckoutOrder value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckoutOrder() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckoutOrder value)  $default,){
final _that = this;
switch (_that) {
case _CheckoutOrder():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckoutOrder value)?  $default,){
final _that = this;
switch (_that) {
case _CheckoutOrder() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String orderId,  String userId,  String? customerName,  String? phoneNumber,  String? pickupNote,  PaymentMethod? paymentMethod,  List<OrderLineItem> items,  double totalPrice,  String status,  int estimatedWaitMinutes,  String pickupToken,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckoutOrder() when $default != null:
return $default(_that.orderId,_that.userId,_that.customerName,_that.phoneNumber,_that.pickupNote,_that.paymentMethod,_that.items,_that.totalPrice,_that.status,_that.estimatedWaitMinutes,_that.pickupToken,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String orderId,  String userId,  String? customerName,  String? phoneNumber,  String? pickupNote,  PaymentMethod? paymentMethod,  List<OrderLineItem> items,  double totalPrice,  String status,  int estimatedWaitMinutes,  String pickupToken,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CheckoutOrder():
return $default(_that.orderId,_that.userId,_that.customerName,_that.phoneNumber,_that.pickupNote,_that.paymentMethod,_that.items,_that.totalPrice,_that.status,_that.estimatedWaitMinutes,_that.pickupToken,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String orderId,  String userId,  String? customerName,  String? phoneNumber,  String? pickupNote,  PaymentMethod? paymentMethod,  List<OrderLineItem> items,  double totalPrice,  String status,  int estimatedWaitMinutes,  String pickupToken,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CheckoutOrder() when $default != null:
return $default(_that.orderId,_that.userId,_that.customerName,_that.phoneNumber,_that.pickupNote,_that.paymentMethod,_that.items,_that.totalPrice,_that.status,_that.estimatedWaitMinutes,_that.pickupToken,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _CheckoutOrder extends CheckoutOrder {
  const _CheckoutOrder({required this.orderId, required this.userId, this.customerName, this.phoneNumber, this.pickupNote, this.paymentMethod, required  List<OrderLineItem> items, required this.totalPrice, required this.status, required this.estimatedWaitMinutes, required this.pickupToken, required this.createdAt, required this.updatedAt}): _items = items,super._();
  

@override final  String orderId;
@override final  String userId;
@override final  String? customerName;
@override final  String? phoneNumber;
@override final  String? pickupNote;
@override final  PaymentMethod? paymentMethod;
 final  List<OrderLineItem> _items;
@override List<OrderLineItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override final  double totalPrice;
@override final  String status;
@override final  int estimatedWaitMinutes;
@override final  String pickupToken;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of CheckoutOrder
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckoutOrderCopyWith<_CheckoutOrder> get copyWith => __$CheckoutOrderCopyWithImpl<_CheckoutOrder>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckoutOrder&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.pickupNote, pickupNote) || other.pickupNote == pickupNote)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.totalPrice, totalPrice) || other.totalPrice == totalPrice)&&(identical(other.status, status) || other.status == status)&&(identical(other.estimatedWaitMinutes, estimatedWaitMinutes) || other.estimatedWaitMinutes == estimatedWaitMinutes)&&(identical(other.pickupToken, pickupToken) || other.pickupToken == pickupToken)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,orderId,userId,customerName,phoneNumber,pickupNote,paymentMethod,const DeepCollectionEquality().hash(_items),totalPrice,status,estimatedWaitMinutes,pickupToken,createdAt,updatedAt);
}

@override
String toString() {
    return 'CheckoutOrder(orderId: $orderId, userId: $userId, customerName: $customerName, phoneNumber: $phoneNumber, pickupNote: $pickupNote, paymentMethod: $paymentMethod, items: $items, totalPrice: $totalPrice, status: $status, estimatedWaitMinutes: $estimatedWaitMinutes, pickupToken: $pickupToken, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CheckoutOrderCopyWith<$Res> implements $CheckoutOrderCopyWith<$Res> {
  factory _$CheckoutOrderCopyWith(_CheckoutOrder value, $Res Function(_CheckoutOrder) _then) = __$CheckoutOrderCopyWithImpl;
@override @useResult
$Res call({
 String orderId, String userId, String? customerName, String? phoneNumber, String? pickupNote, PaymentMethod? paymentMethod, List<OrderLineItem> items, double totalPrice, String status, int estimatedWaitMinutes, String pickupToken, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$CheckoutOrderCopyWithImpl<$Res>
    implements _$CheckoutOrderCopyWith<$Res> {
  __$CheckoutOrderCopyWithImpl(this._self, this._then);

  final _CheckoutOrder _self;
  final $Res Function(_CheckoutOrder) _then;

/// Create a copy of CheckoutOrder
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? orderId = null,Object? userId = null,Object? customerName = freezed,Object? phoneNumber = freezed,Object? pickupNote = freezed,Object? paymentMethod = freezed,Object? items = null,Object? totalPrice = null,Object? status = null,Object? estimatedWaitMinutes = null,Object? pickupToken = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_CheckoutOrder(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,customerName: freezed == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,pickupNote: freezed == pickupNote ? _self.pickupNote : pickupNote // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<OrderLineItem>,totalPrice: null == totalPrice ? _self.totalPrice : totalPrice // ignore: cast_nullable_to_non_nullable
as double,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,estimatedWaitMinutes: null == estimatedWaitMinutes ? _self.estimatedWaitMinutes : estimatedWaitMinutes // ignore: cast_nullable_to_non_nullable
as int,pickupToken: null == pickupToken ? _self.pickupToken : pickupToken // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
