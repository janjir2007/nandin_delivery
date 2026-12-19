# courier: compile and test

This app was written on a machine without Flutter. **It has never been compiled, analyzed or tested.** Please run the steps below and fix what fails. Most failures should be small: a typo, a missing `const`, or a test that finds the wrong text.

Needs the same Flutter as `app/` (Dart `>=3.14.3`, Flutter `>=3.47.0`, see `app/pubspec.lock`).

## 1. Install packages

```bash
cd courier
flutter pub get
```

`pubspec.lock` is a copy of `app/pubspec.lock`, so the shared packages resolve to the same versions. `pub get` only adds `url_launcher`, the one package app/ doesn't use. Commit the updated `pubspec.lock`.

## 2. Analyze

```bash
flutter analyze
```

It should print `No issues found!`. Infos count as failures here, same as in app/.

## 3. Tests

```bash
flutter test
```

| File | What it checks |
|---|---|
| `test/login_test.dart` | code + PIN validation, wrong PIN (backend message), too many attempts (429), store staff refused, offline message, expired token, logout |
| `test/delivery_test.dart` | "Авч явах" → "Замд гарлаа" → "Хүргэж өгсөн" with the confirm sheet; call and map links; amount to collect (cash, QPay weigh-in difference, already paid); "already taken" (409) message and refresh; 15 s polling and pull-to-refresh; offline error + retry |

The tests use a fake `/api/staff` in `test/support.dart` that copies the backend rules (scopes, take, status changes, `toCollect`, `collectedAmount`). Fonts are loaded in `test/flutter_test_config.dart`, so text overflow shows up as a failure.

## 4. Run against the real backend

Start the backend first (`cd backend && npm run migrate && npm run seed && npm run dev`). `migrate` adds the new `orders.collectedAmount` column.

```bash
flutter run                                          # debug: http://localhost:4300 (Android emulator: 10.0.2.2:4300)
flutter run --dart-define=API_URL=http://192.168.1.20:4300   # real phone on the same Wi-Fi
flutter build apk --dart-define=API_URL=https://api.example.mn  # release: API_URL is required
```

`flutter create` was not run. `android/` and `ios/` are copies of app/'s folders, renamed to `mn.nandin.courier` / "Хүргэлт". If Flutter complains about missing generated files, run `flutter create --platforms=android,ios --org mn.nandin --project-name nandin_courier .`, then check that it did not overwrite `AndroidManifest.xml` or `Info.plist`.

## 5. Check by hand (phone or emulator)

Make an order ready in admin (or the store screen) first.

1. **Login**: the screen title is "Хүргэлтийн нэвтрэлт". `K-01` / `1111` shows "Код эсвэл PIN буруу байна." After 10 wrong tries you get "Оролдлого хэт олон байна…". `D-01` / `1234` (store staff) is refused. `K-01` / `1234` logs in.
2. **Авах захиалга**: your name and code show at the top. The ready order shows №, time, address, "N бүтээгдэхүүн", and the amount to collect.
3. **Авч явах**: the app jumps to "Замд". Log in as `K-02` on a second phone: the order must no longer appear there.
4. **Already taken**: on two phones (K-01 and K-02), both open the same ready order and both press "Авч явах". One gets it. The other sees "Энэ захиалгыг өөр хүргэлтийн ажилтан авсан." and the card disappears.
5. **Замд**: check the address, customer name, note ("Тэмдэглэл: …"), items, and amount.
   - The call button opens the phone dialer with the customer's number.
   - "Газрын зураг нээх" opens Google Maps at the pin, or searches the address when the order has no lat/lng.
6. **Замд гарлаа**: the customer app shows "Хүргэлт таны зүг явж байна".
7. **Хүргэж өгсөн**: the sheet repeats the amount. "Болих" changes nothing. "Баталгаажуулах" shows "Хүргэлт баталгаажлаа".
8. **Amounts**:
   - A cash order shows "Бэлнээр авах" and the total.
   - A QPay order weighed heavier shows "Жингийн зөрүү авах" and only the difference.
   - A paid order shows "Төлсөн, QPay".
9. **Түүх**: "Өнөөдөр, N" and "Нийт авсан мөнгө" add up the amounts collected at the door.
10. **Refresh**: an order made ready in admin appears within 15 s without touching the phone. Pull down also refreshes.
11. **Offline**: turn on airplane mode.
    - The first load shows "Холболт тасарлаа" with "Дахин оролдох".
    - With a list already showing, a banner appears and the list stays.
    - Pressing a button shows the Mongolian connection message.
12. **Reduce motion**: turn it on (iOS: Settings → Accessibility → Motion; Android: Remove animations). Tab fades, list stagger, sheets and the map marker should all stop moving.
13. **App names**: the home screen shows "Хүргэлт". It installs next to the customer app without replacing it (different ids).
