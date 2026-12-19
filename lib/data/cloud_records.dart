import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'expense.dart';
import 'payment.dart';

// Existing routes use integers, so IDs stay within JavaScript's exact integer range.
int cloudId() {
  final random = Random.secure();
  return (random.nextInt(1 << 25) * 67108864) + random.nextInt(1 << 26) + 1;
}

CollectionReference<Map<String, dynamic>> get cloudGroups =>
    FirebaseFirestore.instance.collection('groups');

CollectionReference<Map<String, dynamic>> cloudExpenses(int groupId) =>
    cloudGroups.doc('$groupId').collection('expenses');

CollectionReference<Map<String, dynamic>> get accountDirectory =>
    FirebaseFirestore.instance.collection('accountDirectory');

ExpenseGroup decodeGroup(Map<String, dynamic> map) => ExpenseGroup(
  map['id'] as int, map['name'] as String, List<String>.from(map['people'] as List),
  createdBy: map['createdBy'] as String,
  adminUid: map['adminUid'] as String,
  memberIds: Map<String, String>.from(map['memberIds'] as Map),
  description: map['description'] as String,
  createdAt: (map['createdAt'] as Timestamp).toDate(),
);

Map<String, dynamic> encodeGroup(ExpenseGroup group) => {
  'id': group.id, 'name': group.name, 'description': group.description,
  'createdBy': group.createdBy, 'adminUid': group.adminUid,
  'people': group.people, 'memberIds': group.memberIds,
  'memberUids': group.memberIds.values.toSet().toList(),
  'createdAt': Timestamp.fromDate(group.createdAt),
};

Expense decodeExpense(Map<String, dynamic> map) => Expense(
  map['id'] as int, map['groupId'] as int, map['title'] as String,
  map['cents'] as int, map['currency'] as String, map['payer'] as String,
  List<String>.from(map['people'] as List),
  settled: map['settled'] as bool,
  paymentRecords: (map['paymentRecords'] as Map? ?? {}).values.map((v) => decodePayment(Map<String, dynamic>.from(v as Map))).toList(),
  createdAt: (map['createdAt'] as Timestamp).toDate(),
  splitType: map['splitType'] as String,
  customShares: Map<String, int>.from(map['customShares'] as Map),
  payerUid: map['payerUid'] as String,
  participantIds: Map<String, String>.from(map['participantIds'] as Map),
  latitude: (map['latitude'] as num?)?.toDouble(),
  longitude: (map['longitude'] as num?)?.toDouble(),
  locationAccuracy: (map['locationAccuracy'] as num?)?.toDouble(),
  locationCapturedAt: (map['locationCapturedAt'] as Timestamp?)?.toDate(),
);

Map<String, dynamic> encodeExpense(Expense expense) => {
  'id': expense.id, 'groupId': expense.groupId, 'title': expense.title,
  'cents': expense.cents, 'currency': expense.currency,
  'payer': expense.payer, 'people': expense.people, 'settled': expense.settled,
  'createdAt': Timestamp.fromDate(expense.createdAt!),
  'splitType': expense.splitType, 'customShares': expense.customShares,
  'payerUid': expense.payerUid, 'participantIds': expense.participantIds,
  'participantUids': expense.participantIds.values.toSet().toList(),
  'latitude': expense.latitude, 'longitude': expense.longitude,
  'locationAccuracy': expense.locationAccuracy,
  'locationCapturedAt': expense.locationCapturedAt == null ? null :
    Timestamp.fromDate(expense.locationCapturedAt!),
};

DocumentReference<Map<String, dynamic>> expenseDocument(int groupId, int expenseId) =>
    cloudExpenses(groupId).doc('$expenseId');

DocumentReference<Map<String, dynamic>> proofDocument(int groupId, int expenseId, int paymentId) =>
    expenseDocument(groupId, expenseId).collection('paymentProofs').doc('$paymentId');

DocumentReference<Map<String, dynamic>> receivingDocument(int groupId, int expenseId) =>
    expenseDocument(groupId, expenseId).collection('recipient').doc('account');

Payment decodePayment(Map<String, dynamic> map) => Payment(
  id: map['id'] as int,
  groupId: map['groupId'] as int,
  expenseId: map['expenseId'] as int,
  sender: map['sender'] as String,
  receiver: map['receiver'] as String,
  senderUid: map['senderUid'] as String,
  receiverUid: map['receiverUid'] as String,
  participantIndex: map['participantIndex'] as int,
  cents: map['cents'] as int,
  currency: map['currency'] as String,
  method: PaymentMethod.values.byName(map['method'] as String),
  status: PaymentStatus.values.byName(map['status'] as String),
  createdAt: (map['createdAt'] as Timestamp).toDate(),
  reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
);

Map<String, dynamic> encodePayment(Payment payment) => {
  'id': payment.id, 'groupId': payment.groupId, 'expenseId': payment.expenseId,
  'sender': payment.sender, 'receiver': payment.receiver,
  'senderUid': payment.senderUid, 'receiverUid': payment.receiverUid,
  'participantIndex': payment.participantIndex,
  'cents': payment.cents, 'currency': payment.currency,
  'method': payment.method.name, 'status': payment.status.name,
  'createdAt': Timestamp.fromDate(payment.createdAt),
  'reviewedAt': payment.reviewedAt == null ? null : Timestamp.fromDate(payment.reviewedAt!),
};
