# Expense Splitter — Firebase Phase 1

This is a separate copy of your original Flutter project. It uses the same Firebase project, `expense-splitter-90329`, and the existing Firebase configuration and package versions. No additional Firebase packages are required for this phase.

## Implemented in source

- Email/password registration, login and logout call Firebase Authentication.
- Registration creates a profile in Cloud Firestore at `users/{uid}`. The profile contains UID, name, email and a server creation timestamp. No password is written to Firestore.
- On login and app startup, the app loads the profile and private payment settings. Old anonymous sessions are rejected.
- Payment settings are written to `users/{uid}/private/paymentDetails` and read again when signing in. Only save fictional account numbers during development. No payment verification, provider API or money transfer is implemented.
- Routes redirect signed-out users to login; seeded users, groups, expenses and suggested demo members have been removed.
- Group, expense, payment and receipt providers remain local drafts; they are intentionally reset when the authenticated UID changes. The dashboard explains this limitation. Recipient financial details are not shared across accounts until secure UID-based group membership is implemented.
- Existing group, expense, analytics, location, payment and receipt screens have been retained.

## Run on your Windows PC

Extract the ZIP into a NEW directory, e.g. `E:\DocumentsNew\MAD\firebase_phase_1`. Do not overwrite the original project. Open PowerShell in the extracted project directory containing `pubspec.yaml`.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d web-server --web-port 5051
```

Use the localhost URL printed by Flutter in Chrome. If port 5051 is occupied, stop the old app with Ctrl+C or select another free port.

## Firestore security rules

The provided `firestore.rules` is a restrictive **phase-1-only** rule set. It allows registered users to read their own profile and read/write their own private payment settings. It prohibits anonymous access, listing all users, cross-account access, and access to any other collection. Do not deploy it blindly if you already rely on rules for other app modules or projects.

Review the current rules at Firebase Console > Firestore Database > Rules. Your earlier owner-only /users rule may already permit the phase-1 operations. For an otherwise unused project, after reviewing the supplied rules, publish the file through the Console or run:

```powershell
firebase deploy --only firestore:rules --project expense-splitter-90329
```

Publishing changes the active rules for this project. This was NOT done by ChatGPT.

## Verify the integration

1. Open the app, create a new test account (not the old local demo account).
2. In Firebase Console > Authentication > Users, check that the email appears with a Firebase UID.
3. In Firebase Console > Firestore Database > Data, check `users/{uid}` for name, email and UID.
4. In the app, open Profile > Payment Settings. Use fictional receiving details, save, then check Firestore `users/{uid}/private/paymentDetails`.
5. Log out and login using the same test account; verify the profile and payment settings still appear.
6. Refresh the page at the same URL; verify the session restores.
7. Register a second test account. Verify its settings are empty and it has a separate UID/profile. Use Firestore Rules Playground/authenticated emulator tests to verify that its UID cannot read the first account's profile or private settings.
8. Try an incorrect password and a duplicate signup. Verify error messages and that private screens remain inaccessible while signed out.

If signup reports account setup incomplete, check the Firestore rules; an Auth account might already exist. Try signing in with the same credentials (the app can create a missing profile on login). Do not repeatedly attempt signup.

## Remaining phases

- UID-based group membership, invitations, and access rules.
- Cloud expenses and split calculations with group admin restrictions.
- Transaction-safe payment requests, approval/rejection and history.
- Shared recipient payment settings only with explicit access checks.
- Firebase Storage for receipt images.
- GPS readable address persistence and Android/device testing.
- Full integration and security rule tests.

## Validation limits

The source and references were inspected and the ZIP was verified, but Flutter/Dart were not installed in the workspace. Flutter analyze, Flutter tests, real Firebase authentication, Firestore operations and deployed security rules have not been executed here. Run the commands and share any errors. No changes were made to your original ZIP or live Firebase project.
