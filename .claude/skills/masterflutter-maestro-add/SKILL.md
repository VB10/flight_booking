---
name: masterflutter-maestro-add
description: >-
  Adds a Maestro end-to-end flow for a screen on the iOS simulator: test ids
  through ProductKeys + TestId (shared with widget tests), a flow under
  .maestro/ reusing the login subflows, and a run through
  scripts/maestro_test.sh. Use when the user runs /masterflutter-maestro-add or
  asks for an E2E / Maestro / simulator UI test of a screen or user journey.
---

# Add a Maestro E2E Flow

## When to apply

- User invokes **`/masterflutter-maestro-add`** or asks for an end-to-end test of
  a user journey (real app, real backend).
- Single-screen behaviour without a backend belongs in a widget test:
  **`/masterflutter-widget-test-add`**.

## Prerequisites

- Maestro CLI, Xcode with an iPhone simulator, Flutter.
- Bundle id `com.example.flightBooking`, backend on `:8080`
  (test account `user@test.com` / `123456`).

## Test ids

- Every id lives in `lib/product/util/keys/product_keys.dart`.
- Wrap the widget with `TestId(ProductKeys.x, child: ...)`. Maestro cannot see
  Flutter keys; it reads the semantics identifier as `id:`.
- Flows repeat the strings: change them together.
- Select by `id:`. Text is only for what has no id (ui_kit `AppDialog` buttons,
  system sheets, snackbars) and must match EN and TR: `"Confirm|Onayla"`.
- Maestro text selectors are regex over the whole label; end a prefix with `.*`.

## Checklist

1. **Add missing ids** to `ProductKeys` and wrap the widgets.
2. **Write the flow** as `.maestro/<journey>.yaml`. Only top-level files are
   tests (`.maestro/config.yaml`); reusable steps go to `.maestro/subflows/`.
   ```yaml
   appId: com.example.flightBooking
   ---
   - runFlow: subflows/login.yaml        # clean state -> flight list
   - tapOn:
       id: "flight_cart_button"
   - extendedWaitUntil:
       visible:
         id: "cart_pay_button"
       timeout: 10000
   ```
3. **Wait, never sleep**: `extendedWaitUntil` after every navigation or request.
4. **Assert the outcome**, and for failure paths also what must not appear.
5. **Run**:
   ```bash
   ./scripts/maestro_test.sh                          # simulator, backend, build, all flows
   ./scripts/maestro_test.sh --no-build .maestro/<journey>.yaml
   ./scripts/maestro_test.sh --record                 # video in .maestro/recordings/
   DEVICE=<udid> ./scripts/maestro_test.sh            # a specific simulator
   ```
   Run the whole set **twice** before calling it stable.
6. **Id not found?** With the screen open, run `maestro hierarchy` and look for
   `resource-id`. Screenshots of failures are under `~/.maestro/tests/`.

## iOS gotchas (hit in this repo)

- **"Save Password?" sheet** appears after a successful login (the form uses
  `AutofillGroup`) and hides the app from Maestro: the error is only
  "id not visible". `subflows/login.yaml` dismisses it (`Not Now`; the Turkish
  `Şimdi Değil` is not verified, the test simulator is in English).
- **Snackbar covers bottom buttons**: it follows to the next screen. `tapOn`
  reports success but hits the snackbar. Wait for it with `notVisible` first
  (see `checkout.yaml`).
- **Simulator window**: Xcode 27.2 here has `DeviceHub.app` and no
  `Simulator.app`; the script tries both.

## Other things to know

- `launchApp: clearState: true` is enough to start at login: the session is
  stored in the app container, not the keychain.
- `submit_login.yaml` presses Enter (the password field is
  `TextInputAction.done`) so the keyboard cannot cover the submit button.
- The splash update dialog comes from Remote Config defaults (no fetch today).
  `launch_to_login.yaml` would dismiss an optional one (never triggered so far);
  a forced one would block every flow.
- Backend error messages are Turkish in every app language.

## Do not

- Select by translated text when an id exists, or by coordinates.
- Add fixed delays.
- Commit recordings.

## Reference code in this repo

- `.maestro/login_success.yaml`, `login_wrong_password.yaml`, `checkout.yaml`
- `.maestro/subflows/`
- `scripts/maestro_test.sh`, `lib/product/widget/test_id/test_id.dart`

## Invocation

- **`/masterflutter-maestro-add {journey}`** — or just describe the task; the
  description above triggers this skill automatically.
