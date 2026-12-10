/// Single registry of UI test ids. Widget tests find them as `ValueKey`,
/// Maestro as the accessibility `id`, so tests survive a language change.
/// Maestro flows in `.maestro/` repeat these strings — change them together.
abstract final class ProductKeys {
  static const String loginEmail = 'login_email_field';
  static const String loginPassword = 'login_password_field';
  static const String loginSubmit = 'login_submit_button';
  static const String loginTestAccount = 'login_test_account_button';

  static const String flightCartButton = 'flight_cart_button';
  static String flightAddToCart(int flightId) => 'flight_add_button_$flightId';

  static const String cartPay = 'cart_pay_button';
  static const String cartError = 'cart_error_view';
  static const String cartSuccess = 'cart_success_view';
  static const String cartBackToFlights = 'cart_back_to_flights_button';
}
