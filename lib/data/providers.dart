import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'biometric_service.dart';

import 'expense.dart';
import 'cloud_records.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ================= EXPENSES =================

final expensesProvider = NotifierProvider<ExpensesNotifier, List<Expense>>(
  ExpensesNotifier.new,
);

// Server snapshots are authoritative. Pending local writes are not shown as saved.
final groupSnapshotsProvider = StreamProvider<List<ExpenseGroup>>((ref) {
  final uid = ref.watch(appUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value([]);
  return cloudGroups.where('memberUids', arrayContains: uid)
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.hasPendingWrites && !snapshot.metadata.isFromCache)
      .map((snapshot) => snapshot.docs.map((doc) => decodeGroup(doc.data())).toList());
});

final expenseSnapshotsProvider = StreamProvider.autoDispose.family<List<Expense>, int>((ref, groupId) {
  final uid = ref.watch(appUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value([]);
  return cloudExpenses(groupId).snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.hasPendingWrites && !snapshot.metadata.isFromCache)
      .map((snapshot) => snapshot.docs.map((doc) => decodeExpense(doc.data())).toList());
});

final cloudRecordsStatusProvider = Provider<String?>((ref) {
  final groups = ref.watch(groupSnapshotsProvider);
  if (groups.hasError) return 'Could not load groups. Check connection and Firestore rules.';
  if (groups.isLoading) return 'Loading groups from Firebase...';
  for (final group in groups.asData?.value ?? <ExpenseGroup>[]) {
    final expenses = ref.watch(expenseSnapshotsProvider(group.id));
    if (expenses.hasError) return 'Could not load some expenses. Check connection and Firestore rules.';
    if (expenses.isLoading) return 'Loading expenses from Firebase...';
  }
  return null;
});

class ExpensesNotifier extends Notifier<List<Expense>> {
  @override
  List<Expense> build() {
    final groups = ref.watch(groupsProvider);
    return [
      for (final group in groups)
        ...(ref.watch(expenseSnapshotsProvider(group.id)).asData?.value ?? <Expense>[]),
    ];
  }

  bool hasActivePayments(int expenseId) =>
      state.any((e) => e.id == expenseId && e.paymentRecords.isNotEmpty);

  bool isAdmin(int groupId) {
    final uid = ref.read(appUserProvider)?.uid;
    return uid != null && ref.read(groupsProvider).any((g) => g.id == groupId && g.adminUid == uid);
  }

  bool canModifyExpense(int expenseId) {
    final expense = state.where((e) => e.id == expenseId).firstOrNull;
    return expense != null && isAdmin(expense.groupId) && !hasActivePayments(expenseId);
  }

  void ensureEditable(int expenseId) {
    if (!canModifyExpense(expenseId)) throw StateError('Only the admin may edit an unprotected expense.');
  }

  bool validExpense(Expense e) =>
      e.title.trim().isNotEmpty && e.payer.isNotEmpty && e.currency.isNotEmpty &&
      e.people.toSet().length == e.people.length &&
      ['Equal', 'Custom', 'Percentage'].contains(e.splitType) && e.isValidSplit;

  Expense _withIds(Expense expense) {
    final group = ref.read(groupsProvider).where((g) => g.id == expense.groupId).firstOrNull;
    if (group == null || !isAdmin(group.id)) throw StateError('Only the group admin can save expenses.');
    if (!validExpense(expense)) throw ArgumentError('Invalid expense or split amounts.');
    final payerUid = group.memberIds[expense.payer];
    if (payerUid == null || expense.people.any((person) => !group.memberIds.containsKey(person))) {
      throw StateError('Select current registered group members.');
    }
    return expense.copyWith(payerUid: payerUid, participantIds: {
      for (final person in expense.people) person: group.memberIds[person]!,
    });
  }

  Future<int> add(
    int group, String title, int cents, String currency, String payer,
    List<String> people, {String splitType = 'Equal',
    Map<String, int> customShares = const {}, double? latitude,
    double? longitude, double? locationAccuracy, DateTime? locationCapturedAt,
  }) async {
    final id = cloudId();
    final expense = _withIds(Expense(id, group, title, cents, currency, payer, people,
        createdAt: DateTime.now(), splitType: splitType, customShares: customShares, latitude: latitude,
        longitude: longitude, locationAccuracy: locationAccuracy, locationCapturedAt: locationCapturedAt));
    final uid = ref.read(appUserProvider)?.uid;
    final document = cloudExpenses(group).doc('$id');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      if ((await tx.get(document)).exists) throw StateError('ID collision. Try again.');
      tx.set(document, encodeExpense(expense));
    });
    if (ref.read(appUserProvider)?.uid == uid && isAdmin(group) && !state.any((e) => e.id == id)) {
      state = [...state, expense];
    }
    return id;
  }

  Future<void> update(Expense expense) async {
    ensureEditable(expense.id);
    final original = state.firstWhere((e) => e.id == expense.id);
    if (expense.groupId != original.groupId) throw StateError('An expense cannot move between groups.');
    final updated = _withIds(expense.copyWith(createdAt: original.createdAt));
    final document = cloudExpenses(expense.groupId).doc('${expense.id}');
    await document.update(encodeExpense(updated));
  }

  Future<void> toggle(int id) async {
    ensureEditable(id);
    final expense = state.firstWhere((e) => e.id == id);
    final document = cloudExpenses(expense.groupId).doc('$id');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snapshot = await tx.get(document);
      if (!snapshot.exists) throw StateError('Expense not found.');
      tx.update(document, {'settled': !(snapshot.data()!['settled'] as bool)});
    });
  }

  Future<void> remove(int id) async {
    ensureEditable(id);
    final expense = state.firstWhere((e) => e.id == id);
    await cloudExpenses(expense.groupId).doc('$id').delete();
    state = state.where((e) => e.id != id).toList();
  }

  Future<void> restore(Expense expense) async {
    if (!isAdmin(expense.groupId)) throw StateError('Only the admin can restore this expense.');
    final restored = _withIds(expense);
    final document = cloudExpenses(expense.groupId).doc('${expense.id}');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      if ((await tx.get(document)).exists) throw StateError('Expense already exists.');
      tx.set(document, encodeExpense(restored));
    });
  }
}

// ================= PAYMENT ACCOUNT DETAILS =================

class PaymentDetails {
  final String jazzCashNumber;
  final String jazzCashAccountTitle;

  final String easyPaisaNumber;
  final String easyPaisaAccountTitle;

  final String bankName;
  final String bankAccountTitle;
  final String bankAccountNumber;
  final String bankIban;

  const PaymentDetails({
    this.jazzCashNumber = '',
    this.jazzCashAccountTitle = '',
    this.easyPaisaNumber = '',
    this.easyPaisaAccountTitle = '',
    this.bankName = '',
    this.bankAccountTitle = '',
    this.bankAccountNumber = '',
    this.bankIban = '',
  });

  Map<String, dynamic> toFirestore() => {
    'jazzCashNumber': jazzCashNumber,
    'jazzCashAccountTitle': jazzCashAccountTitle,
    'easyPaisaNumber': easyPaisaNumber,
    'easyPaisaAccountTitle': easyPaisaAccountTitle,
    'bankName': bankName,
    'bankAccountTitle': bankAccountTitle,
    'bankAccountNumber': bankAccountNumber,
    'bankIban': bankIban,
  };

  factory PaymentDetails.fromFirestore(Map<String, dynamic>? data) {
    String read(String key) => data?[key] is String ? data![key] as String : '';
    return PaymentDetails(
      jazzCashNumber: read('jazzCashNumber'),
      jazzCashAccountTitle: read('jazzCashAccountTitle'),
      easyPaisaNumber: read('easyPaisaNumber'),
      easyPaisaAccountTitle: read('easyPaisaAccountTitle'),
      bankName: read('bankName'),
      bankAccountTitle: read('bankAccountTitle'),
      bankAccountNumber: read('bankAccountNumber'),
      bankIban: read('bankIban'),
    );
  }

  // Check whether JazzCash details are available.

  bool get hasJazzCash {
    return jazzCashNumber.isNotEmpty && jazzCashAccountTitle.isNotEmpty;
  }

  // Check whether Easypaisa details are available.

  bool get hasEasyPaisa {
    return easyPaisaNumber.isNotEmpty && easyPaisaAccountTitle.isNotEmpty;
  }

  // Check whether bank details are available.

  bool get hasBankTransfer {
    return bankName.isNotEmpty &&
        bankAccountTitle.isNotEmpty &&
        (bankAccountNumber.isNotEmpty || bankIban.isNotEmpty);
  }

  // Check whether any payment method is configured.

  bool get hasAnyPaymentMethod {
    return hasJazzCash || hasEasyPaisa || hasBankTransfer;
  }

  // Count configured payment methods.

  int get configuredMethods {
    int count = 0;

    if (hasJazzCash) count++;
    if (hasEasyPaisa) count++;
    if (hasBankTransfer) count++;

    return count;
  }

  // ================= MASK ACCOUNT NUMBER =================

  static String maskNumber(String number) {
    final cleaned = number.trim();

    if (cleaned.isEmpty) {
      return 'Not configured';
    }

    if (cleaned.length <= 4) {
      return List.filled(cleaned.length, '•').join();
    }

    return '••••••${cleaned.substring(cleaned.length - 4)}';
  }

  String get maskedJazzCash => maskNumber(jazzCashNumber);

  String get maskedEasyPaisa => maskNumber(easyPaisaNumber);

  String get maskedBankAccount => maskNumber(bankAccountNumber);

  String get maskedIban => maskNumber(bankIban);

  // ================= COPY PAYMENT DETAILS =================

  PaymentDetails copyWith({
    String? jazzCashNumber,
    String? jazzCashAccountTitle,
    String? easyPaisaNumber,
    String? easyPaisaAccountTitle,
    String? bankName,
    String? bankAccountTitle,
    String? bankAccountNumber,
    String? bankIban,
  }) {
    return PaymentDetails(
      jazzCashNumber: jazzCashNumber ?? this.jazzCashNumber,

      jazzCashAccountTitle: jazzCashAccountTitle ?? this.jazzCashAccountTitle,

      easyPaisaNumber: easyPaisaNumber ?? this.easyPaisaNumber,

      easyPaisaAccountTitle:
          easyPaisaAccountTitle ?? this.easyPaisaAccountTitle,

      bankName: bankName ?? this.bankName,

      bankAccountTitle: bankAccountTitle ?? this.bankAccountTitle,

      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,

      bankIban: bankIban ?? this.bankIban,
    );
  }
}

// ================= USER PROFILE =================

class AppUser {
  final String uid;
  final String name;
  final String email;
  String get memberKey => email.trim().toLowerCase();

  // NEW: User's receiving account details.

  final PaymentDetails paymentDetails;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.paymentDetails = const PaymentDetails(),
  });

  AppUser copyWith({
    String? name,
    String? email,
    PaymentDetails? paymentDetails,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,

      email: email ?? this.email,

      paymentDetails: paymentDetails ?? this.paymentDetails,
    );
  }
}

// ================= USER PROVIDER =================

final appUserProvider = NotifierProvider<AppUserNotifier, AppUser?>(
  AppUserNotifier.new,
);

final startupMessageProvider = NotifierProvider<StartupMessageNotifier, String?>(
  StartupMessageNotifier.new,
);

class StartupMessageNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setMessage(String? message) => state = message;
}

class AppUserNotifier extends Notifier<AppUser?> {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  AppUser? build() => null;

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _paymentDetails(String uid) =>
      _profile(uid).collection('private').doc('paymentDetails');

  String _authError(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'network-request-failed':
        return 'Check your internet connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'Enable Email/Password authentication in Firebase.';
      default:
        return 'Authentication failed (${error.code}).';
    }
  }

  Future<void> _loadProfile(User user, {String? signupName}) async {
    final profile = _profile(user.uid);
    final document = await profile.get();
    final data = document.data();
    final storedName = data?['name'];
    final name = signupName ??
        (storedName is String && storedName.trim().isNotEmpty
            ? storedName
            : user.displayName ?? user.email?.split('@').first ?? 'User');
    final email = user.email ?? '';
    if (!document.exists) {
      await _db.runTransaction((transaction) async {
        final current = await transaction.get(profile);
        if (!current.exists) {
          transaction.set(profile, {
            'uid': user.uid,
            'name': name,
            'email': email,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });
    }
    if (email.isEmpty || email.contains('/')) throw StateError('Unsupported email address.');
    await accountDirectory.doc(email.toLowerCase()).set({'uid': user.uid});
    final details = await _paymentDetails(user.uid).get();
    if (_auth.currentUser?.uid != user.uid) {
      throw StateError('Your authentication session changed.');
    }
    state = AppUser(
      uid: user.uid,
      name: name,
      email: email,
      paymentDetails: PaymentDetails.fromFirestore(details.data()),
    );
  }

  Future<void> _discardSession() async {
    state = null;
    try {
      await _auth.signOut();
    } catch (_) {
      // Never expose app data after a failed profile load.
    }
  }

  Future<String?> restoreSession() async {
    try {
      final user = await _auth.authStateChanges().first;
      if (user == null) return null;
      if (user.isAnonymous) {
        await _discardSession();
        return null;
      }
      await _loadProfile(user);
      return null;
    } catch (_) {
      await _discardSession();
      return 'Could not load your saved profile. Please log in again.';
    }
  }

  Future<String?> signup(String name, String email, String password) async {
    if (name.trim().isEmpty) return 'Please enter your name';
    if (name.trim().length > 200) return 'Use a name of 200 characters or fewer';
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(name.trim());
      await _loadProfile(user, signupName: name.trim());
      return null;
    } on FirebaseAuthException catch (error) {
      // If account creation succeeded but profile initialization failed,
      // the user can retry by logging in rather than registering again.
      if (_auth.currentUser != null) await _discardSession();
      return _authError(error);
    } catch (_) {
      await _discardSession();
      return 'Account setup incomplete. Try logging in; check Firestore rules.';
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      await _loadProfile(credential.user!);
      return null;
    } on FirebaseAuthException catch (error) {
      if (_auth.currentUser != null) await _discardSession();
      return _authError(error);
    } catch (_) {
      await _discardSession();
      return 'Could not load your profile. Check Firestore rules and connection.';
    }
  }

  // ================= WALLET NUMBER NORMALIZATION =================

  String normalizeWalletNumber(String number) {
    String cleaned = number.trim().replaceAll(RegExp(r'[\s\-()]'), '');

    // Convert +923001234567 to 03001234567.

    if (cleaned.startsWith('+92')) {
      cleaned = '0${cleaned.substring(3)}';
    } else if (cleaned.startsWith('0092')) {
      cleaned = '0${cleaned.substring(4)}';
    } else if (cleaned.startsWith('92') && cleaned.length == 12) {
      cleaned = '0${cleaned.substring(2)}';
    }

    return cleaned;
  }

  // ================= WALLET NUMBER VALIDATION =================

  bool isValidWalletNumber(String number) {
    final cleaned = normalizeWalletNumber(number);

    return RegExp(r'^03[0-9]{9}$').hasMatch(cleaned);
  }

  // ================= BANK ACCOUNT VALIDATION =================

  bool isValidBankAccount(String number) {
    final cleaned = number.trim().replaceAll(RegExp(r'[\s\-]'), '');

    // Basic format validation only.
    // It does not verify the actual bank account.

    return RegExp(r'^[0-9]{6,34}$').hasMatch(cleaned);
  }

  // ================= IBAN NORMALIZATION =================

  String normalizeIban(String iban) {
    return iban.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
  }

  // ================= IBAN VALIDATION =================

  bool isValidIban(String iban) {
    final cleaned = normalizeIban(iban);

    // Pakistani IBAN contains 24 characters.

    if (!RegExp(r'^PK[0-9]{2}[A-Z]{4}[A-Z0-9]{16}$').hasMatch(cleaned)) {
      return false;
    }

    // Standard IBAN checksum validation.

    final rearranged = cleaned.substring(4) + cleaned.substring(0, 4);

    int remainder = 0;

    for (final code in rearranged.codeUnits) {
      if (code >= 48 && code <= 57) {
        remainder = (remainder * 10 + code - 48) % 97;
      } else if (code >= 65 && code <= 90) {
        remainder = (remainder * 100 + code - 55) % 97;
      } else {
        return false;
      }
    }

    return remainder == 1;
  }

  // ================= UPDATE PAYMENT DETAILS =================

  Future<String?> updatePaymentDetails({
    String jazzCashNumber = '',
    String jazzCashAccountTitle = '',
    String easyPaisaNumber = '',
    String easyPaisaAccountTitle = '',
    String bankName = '',
    String bankAccountTitle = '',
    String bankAccountNumber = '',
    String bankIban = '',
  }) async {
    final user = state;

    if (user == null) {
      return 'Please log in first';
    }

    if (_auth.currentUser?.uid != user.uid) {
      return 'Please log in again';
    }

    final jazzCash = normalizeWalletNumber(jazzCashNumber);

    final easyPaisa = normalizeWalletNumber(easyPaisaNumber);

    final jazzTitle = jazzCashAccountTitle.trim();

    final easyTitle = easyPaisaAccountTitle.trim();

    final cleanBankName = bankName.trim();

    final cleanBankTitle = bankAccountTitle.trim();

    final cleanBankAccount = bankAccountNumber.trim().replaceAll(
      RegExp(r'[\s\-]'),
      '',
    );

    final cleanIban = normalizeIban(bankIban);

    // ================= VALIDATE JAZZCASH =================

    if (jazzCash.isNotEmpty || jazzTitle.isNotEmpty) {
      if (!isValidWalletNumber(jazzCash)) {
        return 'Enter a valid JazzCash mobile number';
      }

      if (jazzTitle.isEmpty) {
        return 'Enter the JazzCash account title';
      }
    }

    // ================= VALIDATE EASYPAISA =================

    if (easyPaisa.isNotEmpty || easyTitle.isNotEmpty) {
      if (!isValidWalletNumber(easyPaisa)) {
        return 'Enter a valid Easypaisa mobile number';
      }

      if (easyTitle.isEmpty) {
        return 'Enter the Easypaisa account title';
      }
    }

    // ================= VALIDATE BANK DETAILS =================

    final hasBankInput =
        cleanBankName.isNotEmpty ||
        cleanBankTitle.isNotEmpty ||
        cleanBankAccount.isNotEmpty ||
        cleanIban.isNotEmpty;

    if (hasBankInput) {
      if (cleanBankName.isEmpty) {
        return 'Enter your bank name';
      }

      if (cleanBankTitle.isEmpty) {
        return 'Enter your bank account title';
      }

      if (cleanBankAccount.isEmpty && cleanIban.isEmpty) {
        return 'Enter a bank account number or IBAN';
      }

      if (cleanBankAccount.isNotEmpty &&
          !isValidBankAccount(cleanBankAccount)) {
        return 'Enter a valid bank account number';
      }

      if (cleanIban.isNotEmpty && !isValidIban(cleanIban)) {
        return 'Enter a valid Pakistani IBAN';
      }
    }

    // ================= CREATE PAYMENT DETAILS =================

    final details = PaymentDetails(
      jazzCashNumber: jazzCash,
      jazzCashAccountTitle: jazzTitle,
      easyPaisaNumber: easyPaisa,
      easyPaisaAccountTitle: easyTitle,
      bankName: cleanBankName,
      bankAccountTitle: cleanBankTitle,
      bankAccountNumber: cleanBankAccount,
      bankIban: cleanIban,
    );

    try {
      await _paymentDetails(user.uid).set(details.toFirestore());
      if (_auth.currentUser?.uid != user.uid || state?.uid != user.uid) {
        return 'Your login has changed';
      }
      state = user.copyWith(paymentDetails: details);
      return null;
    } on FirebaseException catch (error) {
      return 'Could not save payment details (${error.code}).';
    } catch (_) {
      return 'Could not save payment details. Try again.';
    }
  }

  Future<String?> shareReceivingDetails(int expenseId, {bool revoke = false}) async {
    final user = state;
    final expense = ref.read(expensesProvider).where((e) => e.id == expenseId).firstOrNull;
    if (user == null || expense == null || user.uid != expense.payerUid) {
      return 'Only the original payer can share receiving details.';
    }
    try {
      final document = receivingDocument(expense.groupId, expense.id);
      if (revoke) {
        await document.delete();
      } else {
        if (!user.paymentDetails.hasAnyPaymentMethod) return 'Configure your payment settings first.';
        await document.set(user.paymentDetails.toFirestore());
      }
      return null;
    } on FirebaseException catch (e) {
      return 'Could not update receiving details (${e.code}).';
    }
  }

  Future<String?> logout() async {
    try {
      final currentEmail = state?.email;
      await _auth.signOut();
      state = null;
      if (currentEmail != null) {
        await BiometricService().clearPreference(currentEmail);
      }
      return null;
    } catch (_) {
      return 'Logout failed. Please try again.';
    }
  }
}

// ================= CURRENT PAYMENT DETAILS PROVIDER =================

final paymentDetailsProvider = Provider<PaymentDetails>((ref) {
  final user = ref.watch(appUserProvider);

  return user?.paymentDetails ?? const PaymentDetails();
});

// ================= RECIPIENT PAYMENT DETAILS PROVIDER =================

final recipientPaymentSnapshotProvider = StreamProvider.autoDispose.family<PaymentDetails?, int>((ref, expenseId) {
  final user = ref.watch(appUserProvider);
  final expense = ref.watch(expensesProvider).where((e) => e.id == expenseId).firstOrNull;
  if (user == null || expense == null) return Stream.value(null);
  final payer = expense.payerUid == user.uid;
  if (!payer && (expense.settled || expense.participantIds[user.memberKey] != user.uid ||
      expense.shareFor(user.memberKey) <= 0)) {
    return Stream.value(null);
  }
  return receivingDocument(expense.groupId, expense.id).snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites && !s.metadata.isFromCache)
      .map((s) => s.exists ? PaymentDetails.fromFirestore(s.data()) : null);
});

final recipientPaymentDetailsProvider = Provider.family<PaymentDetails?, int>((ref, expenseId) {
  return ref.watch(recipientPaymentSnapshotProvider(expenseId)).asData?.value;
});

// ================= GROUPS =================

final groupsProvider = NotifierProvider<GroupsNotifier, List<ExpenseGroup>>(
  GroupsNotifier.new,
);

class GroupsNotifier extends Notifier<List<ExpenseGroup>> {
  @override
  List<ExpenseGroup> build() => ref.watch(groupSnapshotsProvider).asData?.value ?? [];

  AppUser _user() {
    final user = ref.read(appUserProvider);
    if (user == null) throw StateError('Please log in.');
    return user;
  }

  Future<Map<String, String>> _resolve(List<String> emails) async {
    final result = <String, String>{};
    for (final raw in emails) {
      final email = raw.trim().toLowerCase();
      if (!email.contains('@') || email.contains('/')) throw ArgumentError('Enter a registered email: $email');
      final document = await accountDirectory.doc(email).get(const GetOptions(source: Source.server));
      final uid = document.data()?['uid'];
      if (uid is! String || uid.isEmpty) throw StateError('No registered member found for $email. Ask them to sign in first.');
      result[email] = uid;
    }
    return result;
  }

  Future<int> add(String name, List<String> people, {String? createdBy, String description = ''}) async {
    final user = _user();
    final members = await _resolve(people.where((p) => p.trim().toLowerCase() != user.memberKey).toList());
    members[user.memberKey] = user.uid;
    if (members.length < 2 || members.length > 30) throw StateError('A group must contain 2–30 registered members.');
    final id = cloudId();
    final group = ExpenseGroup(id, name.trim(), members.keys.toList(),
        createdBy: user.memberKey, adminUid: user.uid, memberIds: members, description: description.trim());
    final document = cloudGroups.doc('$id');
    await document.set(encodeGroup(group));
    if (ref.read(appUserProvider)?.uid == user.uid && !state.any((g) => g.id == id)) {
      state = [...state, group];
    }
    return id;
  }

  Future<void> _modify(int id, ExpenseGroup Function(ExpenseGroup) change) async {
    final uid = _user().uid;
    final document = cloudGroups.doc('$id');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snapshot = await tx.get(document);
      if (!snapshot.exists) throw StateError('Group not found.');
      final group = decodeGroup(snapshot.data()!);
      if (group.adminUid != uid) throw StateError('Only the group admin can change this group.');
      tx.update(document, encodeGroup(change(group)));
    });
  }

  Future<void> addMembers(int groupId, List<String> people) async {
    final newMembers = await _resolve(people);
    await _modify(groupId, (group) {
      final members = {...group.memberIds, ...newMembers};
      if (members.length > 30) throw StateError('Maximum 30 members.');
      return group.copyWith(people: members.keys.toList(), memberIds: members);
    });
  }

  Future<void> removeMember(int groupId, String person) async {
    if (ref.read(expensesProvider).where((e) => e.groupId == groupId)
        .any((e) => e.paymentRecords.any((p) => p.isPending && (p.sender == person || p.receiver == person)))) {
      throw StateError('Review this member’s pending payments before removing them.');
    }
    await _modify(groupId, (group) {
      if (person == group.createdBy) throw StateError('The admin cannot be removed.');
      final members = {...group.memberIds}..remove(person);
      return group.copyWith(people: members.keys.toList(), memberIds: members);
    });
  }

  Future<void> updateDetails(int groupId, {required String name, required String description}) =>
      _modify(groupId, (group) => group.copyWith(name: name.trim(), description: description.trim()));
}

// ================= SETTINGS =================

final settingsProvider = NotifierProvider<SettingsNotifier, bool>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setDark(bool value) {
    state = value;
  }
}

// ================= BALANCES =================

// Existing expense-based calculation.
// Retained for compatibility.

Map<String, Map<String, int>> balancesFor(List<Expense> expenses) {
  final result = <String, Map<String, int>>{};

  for (final e in expenses.where((e) => !e.settled)) {
    if (e.people.isEmpty) continue;

    final balances = result.putIfAbsent(e.currency, () => {});

    balances[e.payer] = (balances[e.payer] ?? 0) + e.cents;

    for (final entry in e.shares.entries) {
      final person = entry.key;
      final share = entry.value;

      balances[person] = (balances[person] ?? 0) - share;
    }
  }

  return result;
}

// ================= PERSONAL BALANCE =================

class PersonalBalance {
  final int owe;
  final int owed;

  const PersonalBalance({this.owe = 0, this.owed = 0});

  int get net => owed - owe;
}

// Existing personal balance calculation.
// Payment-aware screens use BalanceCalculator.

Map<String, PersonalBalance> personalBalancesFor(
  List<Expense> expenses,
  String person,
) {
  final result = <String, PersonalBalance>{};

  for (final e in expenses.where((e) => !e.settled)) {
    final previous = result[e.currency] ?? const PersonalBalance();

    int owe = previous.owe;
    int owed = previous.owed;

    if (e.payer == person) {
      for (final entry in e.shares.entries) {
        if (entry.key != person) {
          owed += entry.value;
        }
      }
    } else {
      owe += e.shareFor(person);
    }

    result[e.currency] = PersonalBalance(owe: owe, owed: owed);
  }

  return result;
}
