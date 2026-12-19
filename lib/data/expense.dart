import 'payment.dart';

class Expense {
  final int id;
  final int groupId;
  final String title;
  final int cents;
  final String currency;
  final String payer;
  final String payerUid;
  final Map<String, String> participantIds;
  final List<String> people;
  final bool settled;
  final List<Payment> paymentRecords;
  final DateTime? createdAt;

  // Splitting properties
  final String splitType;
  final Map<String, int> customShares;

  // GPS location properties
  final double? latitude;
  final double? longitude;
  final double? locationAccuracy;
  final DateTime? locationCapturedAt;

  const Expense(
    this.id,
    this.groupId,
    this.title,
    this.cents,
    this.currency,
    this.payer,
    this.people, {
    this.settled = false,
    this.paymentRecords = const [],
    this.createdAt,
    this.payerUid = '',
    this.participantIds = const {},
    this.splitType = 'Equal',
    this.customShares = const {},

    // GPS location
    this.latitude,
    this.longitude,
    this.locationAccuracy,
    this.locationCapturedAt,
  });

  // Check whether location is attached
  bool get hasLocation => latitude != null && longitude != null;

  // Formatted expense amount
  String get amount => '$currency ${(cents / 100).toStringAsFixed(2)}';

  // Calculate each participant's share
  Map<String, int> get shares {
    if (people.isEmpty) {
      return {};
    }

    if (splitType != 'Equal' && customShares.isNotEmpty) {
      return Map.unmodifiable(customShares);
    }

    final result = <String, int>{};

    final base = cents ~/ people.length;
    final remainder = cents % people.length;

    for (int i = 0; i < people.length; i++) {
      result[people[i]] = base + (i < remainder ? 1 : 0);
    }

    return result;
  }

  // Get a specific member's share
  int shareFor(String person) {
    return shares[person] ?? 0;
  }

  // Formatted individual share
  String formattedShare(String person) {
    return '$currency '
        '${(shareFor(person) / 100).toStringAsFixed(2)}';
  }

  // Validate splitting information
  bool get isValidSplit {
    if (people.isEmpty || cents <= 0) {
      return false;
    }

    final values = shares;

    if (values.length != people.length || !people.every(values.containsKey)) {
      return false;
    }

    if (values.values.any((value) => value < 0)) {
      return false;
    }

    final total = values.values.fold<int>(0, (sum, value) => sum + value);

    return total == cents;
  }

  // Mark settled or pending
  Expense toggle() {
    return copyWith(settled: !settled);
  }

  // Update expense information
  Expense copyWith({
    int? id,
    int? groupId,
    String? title,
    int? cents,
    String? currency,
    String? payer,
    String? payerUid,
    Map<String, String>? participantIds,
    List<String>? people,
    bool? settled,
    List<Payment>? paymentRecords,
    DateTime? createdAt,
    String? splitType,
    Map<String, int>? customShares,

    // GPS location
    double? latitude,
    double? longitude,
    double? locationAccuracy,
    DateTime? locationCapturedAt,
    bool clearLocation = false,
  }) {
    return Expense(
      id ?? this.id,
      groupId ?? this.groupId,
      title ?? this.title,
      cents ?? this.cents,
      currency ?? this.currency,
      payer ?? this.payer,
      people ?? this.people,
      settled: settled ?? this.settled,
      paymentRecords: paymentRecords ?? this.paymentRecords,
      createdAt: createdAt ?? this.createdAt,
      payerUid: payerUid ?? this.payerUid,
      participantIds: participantIds ?? this.participantIds,
      splitType: splitType ?? this.splitType,
      customShares: customShares ?? this.customShares,

      latitude: clearLocation ? null : latitude ?? this.latitude,

      longitude: clearLocation ? null : longitude ?? this.longitude,

      locationAccuracy: clearLocation
          ? null
          : locationAccuracy ?? this.locationAccuracy,

      locationCapturedAt: clearLocation
          ? null
          : locationCapturedAt ?? this.locationCapturedAt,
    );
  }
}

// ================= GROUP MODEL =================

class ExpenseGroup {
  final int id;
  final String name;
  final List<String> people;
  final String createdBy;
  final String adminUid;
  final Map<String, String> memberIds;
  final DateTime createdAt;
  final String description;

  ExpenseGroup(
    this.id,
    this.name,
    this.people, {
    this.createdBy = '',
    this.adminUid = '',
    this.memberIds = const {},
    DateTime? createdAt,
    this.description = '',
  }) : createdAt = createdAt ?? DateTime.now();

  ExpenseGroup copyWith({
    String? name,
    List<String>? people,
    String? createdBy,
    Map<String, String>? memberIds,
    DateTime? createdAt,
    String? description,
  }) {
    return ExpenseGroup(
      id,
      name ?? this.name,
      people ?? this.people,
      createdBy: createdBy ?? this.createdBy,
      adminUid: adminUid,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
    );
  }
}
