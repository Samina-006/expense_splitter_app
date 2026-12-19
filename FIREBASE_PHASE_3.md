# Expense Splitter — Firebase Phase 3

This is a separate copy of the tested Phase 2 project. Existing Firebase users, profiles, groups and expenses require no migration and are not deleted. The existing Firebase project configuration is unchanged. Do not run old Phase 2 clients against expenses that have payment records.

## Setup on Windows

Open the extracted `expense_splitter_lab_events` folder in VS Code. Stop previous Flutter runs (Ctrl+C). In the project terminal:

```powershell
flutter pub get
flutter analyze
flutter test
```

The ZIP has been inspected but these commands have not been run in the preparation environment (Flutter SDK is unavailable). Resolve any errors before deployment. After testing, deploy the new rules:

```powershell
firebase deploy --only firestore:rules --project expense-splitter-90329
flutter run -d web-server --web-port 5053
```

Open the displayed localhost URL. The new rules have not been deployed or compiled by Firebase yet. Prefer an emulator or separate test project for security tests before using real payment data.

## Cash record test with existing accounts

1. Sign in as Mariam. Open the `friends` group and `farewell lunch` expense. Use the payment option and select Cash. Enter PKR 1,000 and an optional test note. Submit a simulated request; do not exchange real money during testing.
2. The request is pending; the debt remains PKR 5,000. A second request for the same expense cannot be submitted until reviewed.
3. Use a separate browser profile, or sign out, and sign in as Samina. Open payment approvals from Profile; approve the request if simulating receipt of cash.
4. Mariam's balance should become PKR -4,000 and Samina's +4,000 if this is their only expense. Test a rejected request too: the balance must not change. Reload or sign out and in to check persistence.
5. In Firestore, open `groups > group ID > expenses > expense ID`. The `paymentRecords` and `paymentTotals` maps show settlement status and amounts (in minor currency units, PKR 1 = 100 paisa). Private proof information is in the `paymentProofs` subcollection. `referenceClaims` is a subcollection of the group, created for noncash methods.

## External methods

The app records payments; it does NOT transfer funds or verify bank or mobile wallet transactions. For a noncash test, the recipient first configures test receiving details from Profile, then explicitly shares those details from their expense detail screen. Use the test reference and a simulated payment request. The recipient checks the reference and approves or rejects manually. A reference cannot be reused by the same sender for the same method within the group, including after rejection. Receiving details are copied per expense and must be re-shared after changes or explicitly revoked. Use fictional account details in testing.

## Implementation and limits

- Existing expense document contains a bounded payment ledger (up to 200 requests per expense), with atomic Firestore transactions. Only participants submit, only the recipient can review, and only approved payments reduce balances. Pending requests reserve the share and block further requests for that expense by that sender.
- References, notes and rejection reasons are stored separately from group-visible summaries, read by the sender/recipient who remain group members. The group admin cannot edit or delete an expense with payment history, even after a rejection. Receiving details are visible to current expense participants while the expense is not manually settled.
- Rules are designed to enforce transitions and prevent overpayments and duplicate references, but have not been tested in an emulator or deployed. Test authorization with a third account, repeated approvals, concurrent submissions, and direct unauthorized writes. Existing group-admin membership changes and Phase 2 custom split validation still need production hardening; the UI blocks removal of members with pending requests, but no cross-expense backend rule enforces this. Membership removal revokes access to shared history. Payment timestamps are client-generated. This is an academic payment-tracking app, not a production payment processor.
- Receipt storage, readable GPS addresses on Android, biometric authentication testing, payment-provider integrations, and end-to-end security testing remain separate work.
