# Expense Splitter

A Flutter app for splitting shared expenses between friends, roommates and travel groups. Members share groups, log expenses with flexible splits, track live balances and record settlements. Everything is stored in Firebase and synced in real time.

**Course:** CS 442 — Mobile Application Development
**Semester:** Fall 2026
**Firebase project:** `expense-splitter-90329`

> **Scope note:** this is an academic payment-*tracking* app. It records who paid whom, but it does **not** move money or verify bank / wallet transactions. Use test accounts and fictional payment details.

---

## Current status

| Area | Status |
|---|---|
| Authentication (Firebase Auth) | Done |
| Groups and members (Firestore) | Done |
| Expenses and splits (Firestore) | Done |
| Payment ledger and approvals (Firestore) | Done, needs emulator testing |
| Firestore security rules | Written, not yet deployed or emulator-tested |
| Currency conversion (REST) | Done |
| GPS location on expenses | Done, address not saved |
| Analytics charts | Done |
| Receipts | **Local only, in memory** (lost on restart) |
| Biometrics | Integrated in code — app lock and sensitive payment actions; device testing required |
| Dark mode | Works, **not persisted** between launches |

---

## Features

**Accounts**
- Email and password sign-up and login (Firebase Authentication)
- Session restored on app start; failed profile loads sign the user out safely
- On login each user publishes an exact-email lookup record so others can add them to groups

**Groups**
- Create a group by entering the **registered email addresses** of members (minimum two)
- The group admin can add or remove members and edit group details
- Removing a member revokes their access; historical records stay
- Group deletion is not implemented

**Expenses**
- Add, edit, delete (with undo) and settle expenses
- Split types: equal, custom amounts, percentage
- Currencies: PKR, USD, EUR, GBP, AED, SAR
- Search and filtering
- GPS coordinates captured on supported devices
- Stored at `groups/{groupId}/expenses/{expenseId}`

**Balances**
- Per-person and per-currency balances, computed from expenses and approved payments only
- Pending payment requests reserve the share but do not reduce the debt

**Payments**
- Methods: Cash, JazzCash, EasyPaisa, Bank Transfer
- Only participants can submit; only the **recipient** can approve or reject
- Pending requests block a second request on the same expense
- Up to 200 payment records per expense, written with atomic Firestore transactions
- Duplicate transaction references are blocked per sender, per method, within a group (also after rejection)
- Notes, references and rejection reasons are kept in private subcollections (`paymentProofs`)
- Receiving details (wallet / bank) are configured in Profile, then shared per expense and can be revoked
- An expense with payment history cannot be edited or deleted by the admin
- Screens: payment, approvals, history, payment settings

**Other**
- Currency converter using the `open.er-api.com` REST API
- Analytics screen with charts (`fl_chart`)
- Receipt capture and viewing via `image_picker`
- Light and dark theme, responsive layout
- Security Settings screen with a biometric toggle and test button

---

## Tech stack

| Technology | Purpose |
|---|---|
| Flutter / Dart | Cross-platform UI |
| Riverpod 3 | State management |
| GoRouter 18 | Navigation with auth redirect |
| Firebase Auth | Authentication |
| Cloud Firestore | Database, real-time streams, transactions |
| `local_auth` | Biometric authentication |
| `shared_preferences` | Local biometric preference |
| `geolocator` + `geocoding` | GPS and reverse geocoding |
| `http` | Currency API |
| `fl_chart` | Analytics |
| `image_picker` | Receipt capture |

---

## Architecture

```
Flutter screens  ->  Riverpod providers  ->  Firestore / Firebase Auth
```

```
lib/
  main.dart                  App entry, Firebase init, session restore
  firebase_options.dart      FlutterFire generated config
  app/                       router, theme, spacing
  data/
    providers.dart           Auth, groups, expenses, settings
    payment_provider.dart    Payment submit / approve / reject
    payment.dart, expense.dart, cloud_records.dart   Models + (de)serialization
    balance_calculator.dart  Balance and remaining-share maths
    biometric_service.dart   local_auth wrapper
    currency_service.dart, location_service.dart, receipt_provider.dart
  presentation/
    screens/                 19 screens
    widgets/                 Shared UI components
firestore.rules              Security rules
test/widget_test.dart        Serialization and balance tests
```

### Firestore data model

```
users/{uid}                          name, email, createdAt
users/{uid}/private/paymentDetails   JazzCash, EasyPaisa, bank details (owner only)
accountDirectory/{email}             { uid }  exact-email lookup, listing blocked
groups/{groupId}                     members, adminUid
groups/{groupId}/expenses/{id}       expense + paymentRecords + paymentTotals
groups/{groupId}/expenses/{id}/paymentProofs/{id}   private notes and references
groups/{groupId}/expenses/{id}/recipient/account    shared receiving details
groups/{groupId}/referenceClaims/{key}              duplicate-reference guard
```

Money is stored in minor units (PKR 1 = 100 paisa).

---

## Getting started

Prerequisites: Flutter SDK (Dart `^3.13.3`), Firebase CLI, Android Studio or VS Code.

```bash
flutter pub get
flutter analyze
flutter test
```

Deploy the security rules **before** first run with this data model:

```bash
firebase deploy --only firestore:rules --project expense-splitter-90329
```

Run:

```bash
flutter run                              # connected Android / iOS device
flutter run -d chrome                    # web (biometrics unavailable)
flutter run -d web-server --web-port 5053
```

Biometrics only work on a **real Android or iOS device or emulator with a fingerprint / face enrolled**. They are intentionally disabled on web and desktop.

---

## Known issues found during review

These are real problems in the current project and should be fixed before testing on Android or iOS.

1. **Android crash risk — `MainActivity` package mismatch.**
   `MainActivity.kt` declares `package com.example.expense_splitter_lab_events`, but the app namespace, `applicationId` and `google-services.json` all use `com.example.expense_splitter_lab`, and the file sits in the `expense_splitter_lab` folder. The `.MainActivity` entry in the manifest will not resolve, so the app is likely to fail on launch on Android.
2. **iOS biometrics will fail.** `Info.plist` has no `NSFaceIDUsageDescription`, and no location or camera / photo usage descriptions either.
3. **Biometrics protect nothing.** The toggle is saved to `SharedPreferences`, but no screen reads it. There is no app lock on launch or resume, and no check before approving a payment, submitting a payment or changing receiving details.
4. **Receipts are lost on restart.** They live in an in-memory Riverpod map. Firebase Storage is not integrated, although the bucket exists in `google-services.json`.
5. **Dark mode resets on every launch.** `SettingsNotifier` holds a plain boolean with no persistence.
6. **Only Auth and Firestore are used.** No Storage, App Check, Messaging, Analytics or Crashlytics.
7. **Rules and payment logic are untested.** The Phase 3 rules are not emulator-tested or confirmed deployed. Split arithmetic and payment timestamps are validated client-side only.
8. **Documentation is scattered.** `FIREBASE_PHASE_2.md`, `FIREBASE_PHASE_3.md` and `docs/ARCHIVED_PHASE_1.md` sit beside this file, and the old README still referred to "Home Tasks" and a different repo layout.

---

## Roadmap

### 1. Biometric security (integrated; device testing remains)
- Android `MainActivity.kt` package mismatch fixed; iOS `NSFaceIDUsageDescription` added
- App lock on launch and when returning from background — implemented
- Biometric confirmation before approving/rejecting payments, submitting payments, editing receiving details, and sharing/revoking them — implemented
- Per-user setting kept device-local; sign-out clears it
- Fallback and lockout messaging, and a clear "unsupported on web" state

### 2. Remaining Firebase integration
- **Firebase Storage** for receipts, with Storage rules (members only)
- **Persist user settings** (dark mode) per user
- **Firebase App Check** to block abuse of the backend
- **Cloud Messaging** for payment request and approval notifications
- **Crashlytics** and **Analytics**
- Verified-email requirement and group invitations
- Emulator-based security rule tests

### 3. Polish
- Save the reverse-geocoded city or address on expenses
- Settlement optimisation (fewer transactions), CSV export, reminders, QR invites

---

## Testing

```bash
flutter analyze
flutter test
```

Current tests cover expense / payment serialization, split validation and balance calculation. There are no widget, integration or Firestore-rules tests yet.

Manual checks for payments and rules are described in `FIREBASE_PHASE_3.md`.

---

## Screenshots

| Home | Add Expense |
|---|---|
| ![Home](docs/screenshots/before/home.png) | ![Add Expense](docs/screenshots/before/add_expense.png) |

---

## Security notes

- Never commit real keys or real banking details. Use fictional data for testing.
- Firestore rules block public access; test them with the emulator or a separate project before using real data.
- This is not a payment processor. No funds are transferred and no provider verification exists.


### Biometric integration test checklist

- [ ] Run `flutter pub get`, `flutter analyze`, and `flutter test`.
- [ ] Test on a physical Android device with fingerprint enrolled.
- [ ] Enable biometrics in Security Settings and verify the prompt.
- [ ] Force-close and reopen the app; verify it locks until biometric success.
- [ ] Background and resume the app; verify it locks again.
- [ ] Verify payment submit, approve, reject, payment-detail save, share, and revoke each require biometrics when enabled.
- [ ] Cancel/fail authentication and verify the protected action does not continue.
- [ ] Disable biometrics and verify app lock and action prompts stop.
- [ ] Sign out and verify the device-local preference is cleared.

The source changes are integrated, but this environment does not have the Flutter SDK, Android SDK, or an enrolled biometric device available. Run the commands above and complete physical-device testing before treating this feature as verified.
