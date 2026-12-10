---
name: masterflutter-widget-test-add
description: >-
  Adds widget tests for a Flutter page with patrol_finders: test ids through
  ProductKeys + TestId (shared with Maestro), fake services registered in GetIt,
  a shared pumpPage helper with theme and localization, and runs them with
  flutter test and hottest. Use when the user runs /masterflutter-widget-test-add
  or asks for a widget / UI test of a screen.
---

# Add a Widget Test for a Page

## When to apply

- User invokes **`/masterflutter-widget-test-add`** or asks to test a screen's UI.
- Cubit-only logic does not need a pumped page; write a plain cubit test
  (see `test/feature/auth/cart/cart_checkout_cubit_test.dart`).

## Test ids

- Every id lives in `lib/product/util/keys/product_keys.dart`.
- Wrap the widget with `TestId(ProductKeys.x, child: ...)`. It gives a
  `ValueKey<String>` (widget tests) and a semantics identifier (Maestro).
- Maestro flows in `.maestro/` repeat the same strings: change them together.
- Find by id, **never** by translated text. Server text and test data
  (booking reference, error message) may be matched as text.

## Checklist

1. **List the behaviours**: what the user does, what must be on screen, which
   service call happens or must not happen.
2. **Add missing ids** to `ProductKeys` and wrap the widgets. A kit widget with
   one obvious instance can be found by type (`$(EmptyState)`, `$(SnackBar)`).
3. **Fakes** go to `test/helpers/fakes.dart`: implement the service interface,
   record the calls, return results the test chooses. No backend, no mocks of
   `Dio`.
4. **Register per test** in `setUp`, straight into `GetIt.instance`:
   ```dart
   setUpPageTests(); // localization, intl, GetIt reset, asset cache clear

   setUp(() {
     service = FakeFlightService();
     GetIt.instance.registerSingleton<IFlightService>(service);
   });
   ```
   Never call `ProductContainer.instance.setup()` in a test.
5. **Pump and act**:
   ```dart
   patrolWidgetTest('pay shows the success view', ($) async {
     await $.pumpPage(const CartPage()); // test/helpers/pump_app.dart
     await $(const Key(ProductKeys.cartPay)).tap();
     expect($(const Key(ProductKeys.cartSuccess)), findsOneWidget);
   });
   ```
   `$('abc')` finds **text**; use `$(const Key(...))` for ids.
6. **Endless animations** (spinner, shimmer, looping Lottie) never settle. Pass
   `settlePolicy: SettlePolicy.noSettle` to that action, hold the fake open with
   a `Completer`, then complete it and `pumpAndSettle()`.
7. **Run** all of these, they must all pass:
   ```bash
   flutter test test/feature/<path>_test.dart
   hottest test/feature/<path>_test.dart
   hottest                                   # whole suite, shared workers
   ```
   `hottest --watch` reruns on save. `hottest --isolate-files` and
   `--fresh-worker-per-test` tell whether a failure comes from shared state.
   Install: `dart pub global activate hottest`.

## Pitfalls

- **Test passes alone, fails in a shared `hottest` worker**: static state from an
  earlier test. `rootBundle` caches asset futures, so `setUpPageTests` clears it
  before and after every test.
- **Raw keys on screen**: translations did not load. `pumpPage` asserts this.
- **Firebase**: pages call analytics inside `try ... on Exception`, so without
  `Firebase.initializeApp` they only print a line. A new analytics call must
  follow the same pattern, otherwise the widget test fails.
- **Navigation**: `pumpPage` has no `GoRouter`. A test that taps a navigating
  button needs a router in the helper.

## Do not

- Find widgets by translated labels.
- Hit a real backend or build the real network / cache layer.
- Add `Future.delayed` to wait for the UI.
- Add production code only for a test, beyond a `TestId`.

## Reference code in this repo

- `test/helpers/pump_app.dart`, `test/helpers/fakes.dart`
- `test/feature/unauth/login/login_page_test.dart`
- `test/feature/auth/cart/cart_page_test.dart`

## Invocation

- **`/masterflutter-widget-test-add {page_path}`** — or just describe the task;
  the description above triggers this skill automatically.
