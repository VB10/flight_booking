# 🎬 v15 — UI Testing (Video İçeriği)

> Flutter Refactoring Masterclass serisinin 15. bölümü için taslak: başlık, özet, anlatım akışı ve
> bilinen sınırlamalar. Issue: [#23](https://github.com/VB10/flight_booking/issues/23)

---

## 📌 Başlık (Title)

**Flutter Refactoring Masterclass: 15- UI Testleri: Patrol Finders, Hottest ve Maestro**

---

## 📝 Kısa Açıklama

Refactor bitti, peki ekranlar hâlâ çalışıyor mu? Her seferinde elle login olup bilet ekleyip ödeme yapmak
yerine bunu teste yaptırıyoruz. Aynı test id'lerini iki katmanda kullanıyoruz: `patrol_finders` ile widget
testi, Maestro ile simülatörde uçtan uca akış. Testleri de `hottest` ile saniyeler içinde koşuyoruz.

---

## 🧭 Anlatım Akışı

1. **Neden UI testi?** Cubit testi `emit` edilen state'i doğrular; butonun cubit'e bağlı olduğunu, hata
   metninin alanın altında göründüğünü, dialog onayından sonra ödemenin başladığını doğrulamaz.
2. **Metinle arama kırılgan.** Dil değişince ya da metin güncellenince test kırılır. Çözüm tek bir id
   listesi: `lib/product/util/keys/product_keys.dart`.
3. **Tek widget, iki katman.** `TestId` hem `ValueKey<String>` (widget testi) hem semantics identifier
   (Maestro, Flutter key'lerini göremez) verir. Id string'i değişirse `.maestro/` ile birlikte değişir.
4. **`patrol_finders`.** `patrolWidgetTest` ve `$`: `$(const Key(ProductKeys.cartPay)).tap()`. `tap` ve
   `enterText` widget görünene kadar bekler, sonra `pumpAndSettle` çağırır. Dikkat: `$('...')` metin arar.
5. **Backend yok.** Fake servisler doğrudan `GetIt`'e kaydedilir, her testten sonra `reset`. Ortak kurulum
   `test/helpers/pump_app.dart` (`setUpPageTests`, `pumpPage`) ve `test/helpers/fakes.dart`.
6. **İki tuzak.** Loading spinner hiç "settle" olmaz: `SettlePolicy.noSettle` + `Completer`. Firebase
   test ortamında yok: analytics çağrıları `try ... on Exception` içinde olduğu için sadece log düşer.
7. **`hottest`.** `flutter test` yerine geçen runner, kodda değişiklik istemez. Sıcak worker'ları yeniden
   kullanır; `hottest --watch` kaydettikçe testi tekrar koşar.

   ```bash
   dart pub global activate hottest
   hottest test/feature
   hottest --watch
   ```

8. **Gerçek hikâye: paylaşılan state.** Login testi tek başına geçti, tüm suite'te bir kez düştü. Sebep:
   `rootBundle` asset future'ını cache'liyor ve önceki testin zone'unda kalıyor. Çözüm her testten önce ve
   sonra `rootBundle.clear()`. `hottest --isolate-files` ile farkı gösterebilirsin.
9. **Maestro.** Gerçek uygulama, gerçek backend, iOS simülatörü. Akışlar `.maestro/` altında:
   `login_success`, `login_wrong_password`, `checkout`.

   ```bash
   ./scripts/maestro_test.sh                          # simülatör, backend, derle, kur, tüm akışlar
   ./scripts/maestro_test.sh --no-build               # kurulu uygulamayla koş
   ./scripts/maestro_test.sh --record                 # ekranı .maestro/recordings/ altına kaydet
   ./scripts/maestro_test.sh .maestro/checkout.yaml   # tek akış
   ```

   Script açık iPhone yoksa bir simülatör açar, backend kapalıysa başlatır, her koşudan önce
   `/debug/reset` çağırır ve sonunda PASS/FAIL yazar.
10. **Claude skill'i.** `/masterflutter-widget-test-add` widget testi adımlarını, `/masterflutter-maestro-add` ise
    Maestro akışını yeni bir ekrana uygular.

---

## 🧪 Testler

| Katman | Dosya | Ne doğruluyor |
|---|---|---|
| Widget | `test/feature/unauth/login/login_page_test.dart` | Boş / geçersiz girişte alan hatası ve servis çağrısı yok; yanlış şifrede snackbar; test hesabı butonu alanları doldurur; başarıda oturum kaydedilir |
| Widget | `test/feature/auth/cart/cart_page_test.dart` | Boş sepet; öde → onayla → başarı ekranı; hata → tekrar dene aynı idempotency key ile başarılı |
| E2E | `.maestro/login_success.yaml`, `.maestro/login_wrong_password.yaml` | Gerçek backend ile giriş |
| E2E | `.maestro/checkout.yaml` | Bilet ekle → sepet → öde → onay → uçuş listesi |

---

## ⚠️ Bilinen Sınırlamalar (videoda söyle)

- `AppDialog` (ui_kit) butonlarının ve boş sepet görünümünün test id'si yok. Widget testi bunları tipten
  bulur, Maestro dialog onayını `Confirm|Onayla` metniyle arar.
- `pumpPage` içinde `GoRouter` yok; sayfalar arası geçiş Maestro'nun işi.
- Maestro akışları sadece iOS simülatörü için; CI'a bağlı değil.
- **Unit test ve coverage bu bölümde yok**, bir sonraki bölümün konusu.

---

## ✅ Yayın Sonrası

- README "Sıradaki bölüm" satırını güncelle.
