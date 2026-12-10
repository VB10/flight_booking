import 'dart:async';

import 'package:flight_booking/core/theme/theme.dart';
import 'package:flight_booking/feature/unauth/login/login_page.dart';
import 'package:flight_booking/product/application/auth/auth_cubit.dart';
import 'package:flight_booking/product/cache/product_cache_keys.dart';
import 'package:flight_booking/product/service/auth_service.dart';
import 'package:flight_booking/product/util/keys/product_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen/gen.dart';
import 'package:get_it/get_it.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:vexana/vexana.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

const _response = LoginResponseModel(
  success: true,
  message: 'ok',
  token: 'fake-token',
  user: UserModel(id: 7, email: 'user@test.com', name: 'Test User'),
);

const _email = Key(ProductKeys.loginEmail);
const _password = Key(ProductKeys.loginPassword);
const _submit = Key(ProductKeys.loginSubmit);
const _testAccount = Key(ProductKeys.loginTestAccount);

TextField _field(PatrolTester $, Key id) =>
    $.tester.widget<TextField>($(id).$(TextField).finder);

void main() {
  setUpPageTests();

  late FakeAuthService service;
  late FakeCacheManager cache;
  late FakeFallbackStore fallback;
  late FakeNetworkManager network;
  late AuthCubit auth;

  setUp(() {
    service = FakeAuthService();
    cache = FakeCacheManager();
    fallback = FakeFallbackStore();
    network = FakeNetworkManager();
    auth = AuthCubit(network, cache, fallback);
    GetIt.instance
      ..registerSingleton<IAuthService>(service)
      ..registerSingleton<AuthCubit>(auth);
  });

  Future<void> submit(PatrolTester $, String email, String password) async {
    await $(_email).$(TextField).enterText(email);
    await $(_password).$(TextField).enterText(password);
    await $(_submit).tap();
  }

  patrolWidgetTest('empty input shows both field errors, no service call', (
    $,
  ) async {
    await $.pumpPage(const LoginPage());

    await $(_submit).tap();

    expect(_field($, _email).decoration?.errorText, isNotEmpty);
    expect(_field($, _password).decoration?.errorText, isNotEmpty);
    expect(service.requests, isEmpty);
  });

  patrolWidgetTest('invalid email shows only the email error', ($) async {
    await $.pumpPage(const LoginPage());

    await submit($, 'not-an-email', '123456');

    expect(_field($, _email).decoration?.errorText, isNotEmpty);
    expect(_field($, _password).decoration?.errorText, isNull);
    expect(service.requests, isEmpty);
  });

  patrolWidgetTest('wrong credentials show the server message in a snackbar', (
    $,
  ) async {
    service.result = const NetworkErrorResult(
      ErrorModel(description: 'Wrong email or password'),
    );
    await $.pumpPage(const LoginPage());

    await submit($, 'user@test.com', 'wrong');

    expect($(SnackBar).$('Wrong email or password'), findsOneWidget);
    expect(service.requests, hasLength(1));
    expect(auth.state.isLoggedIn, isFalse);
  });

  patrolWidgetTest('test account button fills the fields and clears errors', (
    $,
  ) async {
    await $.pumpPage(const LoginPage());
    await $(_submit).tap();

    await $(_testAccount).tap();

    expect(_field($, _email).controller?.text, 'user@test.com');
    expect(_field($, _password).controller?.text, '123456');
    expect(_field($, _email).decoration?.errorText, isNull);
    expect(_field($, _password).decoration?.errorText, isNull);
    expect($(InfoBanner), findsOneWidget);
    expect(service.requests, isEmpty);
  });

  patrolWidgetTest('success sends the input and stores the session', ($) async {
    final gate = Completer<void>();
    service
      ..result = const NetworkSuccessResult(_response)
      ..gate = gate;
    await $.pumpPage(const LoginPage());
    await $(_email).$(TextField).enterText(' user@test.com ');
    await $(_password).$(TextField).enterText('123456');

    // The loading spinner never settles: pump single frames while it is up.
    await $(_submit).tap(settlePolicy: SettlePolicy.noSettle);
    expect($(_submit).$(CircularProgressIndicator), findsOneWidget);

    gate.complete();
    await $.pumpAndSettle();

    expect(service.requests.single.email, 'user@test.com');
    expect(service.requests.single.password, '123456');
    expect(auth.state.isLoggedIn, isTrue);
    expect(auth.state.token, 'fake-token');
    expect(network.token, 'fake-token');
    expect(fallback.read(FallbackKeys.token), 'fake-token');
    expect(cache.writtenModels.single, isA<AuthSessionCacheModel>());
  });
}
