# Expense Splitter — Phase 2 (groups and expenses)

This is a new copy of the working Phase 1 app. The original project and Phase 1 ZIP are unchanged. Existing Firebase accounts remain in project expense-splitter-90329.

## Before running this version

**Publish the NEW firestore.rules before opening this app.** Phase 1 rules only permit user profile and private account settings; Phase 2 needs additional collections. Review the supplied rules against your current Console rules before publishing. The supplied file keeps the Phase 1 profile/private payment rules and adds registered-user directory, groups, and group expense rules. It does not allow public read/write access. If your project contains additional modules beyond this app, merge the rules rather than replacing their access rules. No live rules were deployed here.

Option 1: Firebase Console > Firestore Database > Rules. Copy the contents of this project's firestore.rules, review, and Publish.
Option 2: From PowerShell in the extracted project folder (which contains pubspec.yaml and firebase.json):

```powershell
firebase deploy --only firestore:rules --project expense-splitter-90329
flutter pub get
flutter analyze
flutter test
flutter run -d web-server --web-port 5052
```

Open the URL shown by Flutter. If a previous Flutter instance is running, stop it with Ctrl+C or use a different port as above.

## How Phase 2 works

- The app signs in using the same Phase 1 Firebase Authentication and profile. On each successful sign-in it publishes an exact-email lookup record containing its Firebase UID. Existing users must log in once with this version before they can be found.
- Create a group using registered members' email addresses, not arbitrary names. At least two registered members are required. The group admin may add/remove members and edit group details.
- The existing UI continues using human-readable email labels for member selection and balance display because the former model used names as map keys. The profile/home greeting still shows the user's real name. Firestore records store UID-based admin and participant identities separately; email changes outside the app are not yet supported.
- Group documents: groups/{groupId}. Expense documents: groups/{groupId}/expenses/{expenseId}. Shared cloud snapshots update the relevant screens. Expenses preserve split type, custom shares, currency, settlement, creation time and GPS coordinates. Receipts are still device-local.
- Rule enforcement: signed-in members may read their group and expenses; only the admin may write. Removing a member revokes access; historical records remain. Group deletion is not implemented.
- A group admin can manually settle an expense as before. Shared payment requests are disabled until Phase 3; no real money should be transferred.
- The development-phase banner has been removed from Home. Actual loading/error messages remain.

## Interactive verification

1. Sign in with your existing Phase 1 account using Phase 2 and verify the home screen.
2. Create a second test account through the Phase 2 signup screen. Sign out and sign back in to the original account. Both accounts should have matching records under accountDirectory.
3. Create a group with a new name and enter the second user's registered email. Verify the group document contains two member UIDs and correct admin UID.
4. Add an expense, e.g. PKR 1200, equal split across both accounts. Verify the expense document appears under the group and balances show the proper shares.
5. Test custom and percentage splits, edit and delete/undo as the admin; restart and verify the records persist.
6. Log in using the second account, confirm the group and expense appear and balances are correct. Confirm group edit, expense edit, delete and settlement are not available to the member.
7. Sign up a third account not in the group. Confirm that it cannot view the group or expenses. Verify direct Firestore access and attempted member writes using the Rules Playground or emulator before storing real information.
8. Remove the second account from the group and check that access is revoked. The admin should still see historical expenses.
9. Test GPS coordinates on a supported device only when permissions are granted. The reverse-geocoded city/address is not saved yet.

## Security and scope limits

The exact-email directory allows an authenticated user who already knows an email address to query its UID; listing the directory is blocked. Invitation acceptance and verified-email requirements are not implemented. Use test accounts only, and do not store real banking details until permissions have been tested. Rule validation enforces admin/membership and expense identity constraints, but the per-participant share arithmetic is checked client-side; production financial integrity requires trusted backend validation. Online Firestore access is required for the current snapshots. Editing historical expenses that include removed members requires selecting current group members. No actual payment provider verification is implemented.

No Flutter/Dart SDK or Firebase CLI was available in this workspace. Static import checks and ZIP integrity were checked, but compilation, Flutter tests, rule compilation, live synchronization and adversarial access tests still need to be run on your computer. Original and live Firebase data/rules were not changed.

## What remains / standout ideas

Required: production-ready shared payment requests/recipient-only approval and history; security rules testing; receipt image upload and secure access via Firebase Storage; GPS reverse geocoding to a readable city/address; biometric device authentication and Android SDK/device testing; invitation acceptance and verification; mobile permissions; final responsive UI and device testing.

Standout improvements: settlement optimization (minimize transactions); receipt OCR with manual review; expense analytics and export; group invite links/QR; reminders for unpaid balances; multi-currency split with exchange-date snapshots; audit history and duplicate payment detection; accessible dark mode and polished offline status.
