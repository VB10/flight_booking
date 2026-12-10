import 'package:flight_booking/core/theme/theme.dart';
import 'package:flight_booking/feature/auth/cart/cart_page.dart';
import 'package:flight_booking/product/application/auth/auth_cubit.dart';
import 'package:flight_booking/product/application/cart/cart_cubit.dart';
import 'package:flight_booking/product/service/flight_service.dart';
import 'package:flight_booking/product/util/keys/product_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen/gen.dart';
import 'package:get_it/get_it.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:vexana/vexana.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

const _flight = FlightModel(
  id: 1,
  airline: 'Skyline Air',
  from: 'Istanbul',
  to: 'Ankara',
  departureTime: '08:30',
  arrivalTime: '09:45',
  price: 650,
  duration: '1h 15m',
  date: '2026-12-12',
);

const _paid = CheckoutResponseModel(
  success: true,
  message: 'ok',
  orderId: 1,
  totalPrice: 650,
  bookingReference: 'FB-7K2M9Q',
);

const _pay = Key(ProductKeys.cartPay);
const _error = Key(ProductKeys.cartError);
const _success = Key(ProductKeys.cartSuccess);

void main() {
  setUpPageTests();

  late FakeFlightService service;
  late CartCubit cart;

  setUp(() {
    service = FakeFlightService();
    cart = CartCubit();
    GetIt.instance
      ..registerSingleton<IFlightService>(service)
      ..registerSingleton<CartCubit>(cart)
      ..registerSingleton<AuthCubit>(
        AuthCubit(
          FakeNetworkManager(),
          FakeCacheManager(),
          FakeFallbackStore(),
        ),
      );
  });

  /// Pay, then accept the confirmation dialog (its last button).
  Future<void> payAndConfirm(PatrolTester $) async {
    await $(_pay).tap();
    await $(AppDialog).$(AppButton).at(1).tap();
  }

  patrolWidgetTest('empty cart shows the empty state and cannot pay', (
    $,
  ) async {
    await $.pumpPage(const CartPage());

    expect($(EmptyState), findsOneWidget);

    await $(_pay).tap();

    expect($(AppDialog), findsNothing);
    expect($(SnackBar), findsOneWidget);
    expect(service.keys, isEmpty);
  });

  patrolWidgetTest('pay, confirm, success view with the booking reference', (
    $,
  ) async {
    cart.add(_flight);
    service.results.add(const NetworkSuccessResult(_paid));
    await $.pumpPage(const CartPage());

    await payAndConfirm($);

    expect($(_success), findsOneWidget);
    expect($(_success).$('FB-7K2M9Q'), findsOneWidget);
    expect(service.keys, hasLength(1));
    expect(cart.state.isEmpty, isTrue);
  });

  patrolWidgetTest('error view, then retry succeeds with the same key', (
    $,
  ) async {
    cart.add(_flight);
    service.results.addAll(const [
      NetworkErrorResult(ErrorModel(description: 'timeout')),
      NetworkSuccessResult(_paid),
    ]);
    await $.pumpPage(const CartPage());

    await payAndConfirm($);

    expect($(_error), findsOneWidget);
    expect(cart.state.count, 1);

    await $(_error).$(AppButton).tap();

    expect($(_success), findsOneWidget);
    expect(service.keys, hasLength(2));
    expect(service.keys.first, isNotEmpty);
    expect(service.keys.last, service.keys.first);
  });
}
