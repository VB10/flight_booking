import 'package:flight_booking/core/theme/theme.dart';
import 'package:flight_booking/product/gen/locale_keys.g.dart';
import 'package:flight_booking/product/localization/locales.dart';
import 'package:flight_booking/product/localization/localization_extension.dart';
import 'package:flight_booking/product/localization/product_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Call once at the top of `main()` in every page test file.
///
/// Fakes are registered straight into GetIt (never `ProductContainer.setup()`,
/// which would build the real network and cache) and removed after each test,
/// so nothing leaks into the next one, also in a warm `hottest` worker.
void setUpPageTests() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await ProductLocalization.init();
    await initializeDateFormatting();
  });

  // A cached asset future belongs to the fake-async zone of the test that
  // created it and never completes in another one. Clear before as well as
  // after: in a shared `hottest` worker the earlier test may be from a file
  // that does not clean up.
  setUp(rootBundle.clear);

  tearDown(() async {
    await GetIt.instance.reset();
    rootBundle.clear();
  });
}

extension PumpPage on PatrolTester {
  /// Pumps [page] with the app theme and localization on a phone-sized view.
  Future<void> pumpPage(Widget page) async {
    tester.view
      ..physicalSize = const Size(430, 932)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpWidgetAndSettle(
      ProductLocalization(
        startLocale: Locales.en,
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates: context.productDelegates,
            supportedLocales: context.productSupportedLocales,
            locale: context.productLocale,
            home: page,
          ),
        ),
      ),
    );

    // No localization, no page: fail here instead of in a later finder.
    expect(find.byWidget(page), findsOneWidget);
    // `translate` returns the key itself when the assets did not load, which
    // would let a test pass on an untranslated screen.
    expect(
      LocaleKeys.login_submit.translate,
      isNot(LocaleKeys.login_submit),
    );
  }
}
