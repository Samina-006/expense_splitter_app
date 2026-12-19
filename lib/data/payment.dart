
enum PaymentStatus {
  pending,
  approved,
  rejected,
}

enum PaymentMethod {
  jazzCash,
  easyPaisa,
  cash,
  bankTransfer,
}

class Payment {
  final int id;
  final int expenseId;
  final int groupId;

  final String sender;
  final String receiver;
  final String senderUid;
  final String receiverUid;
  final int participantIndex;

  final int cents;
  final String currency;

  final PaymentMethod method;
  final PaymentStatus status;

  final String transactionReference;
  final String note;

  final DateTime createdAt;
  final DateTime? reviewedAt;

  final String rejectionReason;

  const Payment({
    required this.id,
    required this.expenseId,
    required this.groupId,
    required this.sender,
    required this.receiver,
    this.senderUid = '',
    this.receiverUid = '',
    this.participantIndex = 0,
    required this.cents,
    required this.currency,
    required this.method,
    required this.createdAt,
    this.status = PaymentStatus.pending,
    this.transactionReference = '',
    this.note = '',
    this.reviewedAt,
    this.rejectionReason = '',
  });

  // Formatted payment amount
  String get amount {
    return '$currency ${(cents / 100).toStringAsFixed(2)}';
  }

  // Check payment status
  bool get isPending =>
      status == PaymentStatus.pending;

  bool get isApproved =>
      status == PaymentStatus.approved;

  bool get isRejected =>
      status == PaymentStatus.rejected;

  // Display payment method
  String get methodName {
    switch (method) {
      case PaymentMethod.jazzCash:
        return 'JazzCash';

      case PaymentMethod.easyPaisa:
        return 'Easypaisa';

      case PaymentMethod.cash:
        return 'Cash';

      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
    }
  }

  // Display payment status
  String get statusName {
    switch (status) {
      case PaymentStatus.pending:
        return 'Awaiting Approval';

      case PaymentStatus.approved:
        return 'Approved';

      case PaymentStatus.rejected:
        return 'Rejected';
    }
  }

  // Approve payment
  Payment approve() {
    if (!isPending) return this;

    return copyWith(
      status: PaymentStatus.approved,
      reviewedAt: DateTime.now(),
      rejectionReason: '',
    );
  }

  // Reject payment
  Payment reject(String reason) {
    if (!isPending) return this;

    return copyWith(
      status: PaymentStatus.rejected,
      reviewedAt: DateTime.now(),
      rejectionReason: reason.trim(),
    );
  }

  // Update payment information
  Payment copyWith({
    PaymentStatus? status,
    DateTime? reviewedAt,
    String? rejectionReason,
    String? transactionReference,
    String? note,
  }) {
    return Payment(
      id: id,
      expenseId: expenseId,
      groupId: groupId,
      sender: sender,
      receiver: receiver,
      senderUid: senderUid,
      receiverUid: receiverUid,
      participantIndex: participantIndex,
      cents: cents,
      currency: currency,
      method: method,
      createdAt: createdAt,
      transactionReference: transactionReference ?? this.transactionReference,
      note: note ?? this.note,
      status: status ?? this.status,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      rejectionReason:
          rejectionReason ?? this.rejectionReason,
    );
  }
}
