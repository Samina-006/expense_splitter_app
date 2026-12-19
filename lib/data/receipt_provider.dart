
import 'dart:typed_data';
import 'providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Receipt {
  final int expenseId;
  final String fileName;
  final Uint8List bytes;
  final String uploadedBy;
  final DateTime createdAt;

  const Receipt({
    required this.expenseId,
    required this.fileName,
    required this.bytes,
    required this.uploadedBy,
    required this.createdAt,
  });

  double get sizeInKB => bytes.length / 1024;
}

final receiptsProvider =
    NotifierProvider<ReceiptsNotifier, Map<int, Receipt>>(
  ReceiptsNotifier.new,
);

class ReceiptsNotifier extends Notifier<Map<int, Receipt>> {
  @override
  Map<int, Receipt> build() {
    ref.watch(appUserProvider.select((user) => user?.uid));
    return {};
  }

  void attachReceipt({
    required int expenseId,
    required String fileName,
    required Uint8List bytes,
    required String uploadedBy,
  }) {
    final receipt = Receipt(
      expenseId: expenseId,
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
      uploadedBy: uploadedBy,
      createdAt: DateTime.now(),
    );

    state = {
      ...state,
      expenseId: receipt,
    };
  }

  void removeReceipt(int expenseId) {
    final updated = {...state};

    updated.remove(expenseId);

    state = updated;
  }

  Receipt? getReceipt(int expenseId) {
    return state[expenseId];
  }
}

final expenseReceiptProvider =
    Provider.family<Receipt?, int>((ref, expenseId) {
  final receipts = ref.watch(receiptsProvider);

  return receipts[expenseId];
});
