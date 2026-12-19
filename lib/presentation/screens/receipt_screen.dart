
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/providers.dart';
import '../../data/receipt_provider.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class ReceiptScreen extends ConsumerStatefulWidget {
  final int? expenseId;

  const ReceiptScreen({
    super.key,
    this.expenseId,
  });

  @override
  ConsumerState<ReceiptScreen> createState() =>
      _ReceiptScreenState();
}

class _ReceiptScreenState
    extends ConsumerState<ReceiptScreen> {

  final ImagePicker picker = ImagePicker();

  Uint8List? imageBytes;

  String fileName = '';

  int? selectedExpenseId;

  String? initialUserEmail;

  bool loading = false;

  bool dirty = false;

  static const int maxImageSize =
      5 * 1024 * 1024;

  // ================= INITIALIZATION =================

  @override
  void initState() {
    super.initState();

    initialUserEmail =
        ref.read(appUserProvider)?.email;

    selectedExpenseId = widget.expenseId;

    if (selectedExpenseId != null) {
      loadReceipt(selectedExpenseId!);
    }
  }

  void loadReceipt(int expenseId) {
    final receipt = ref.read(
      receiptsProvider,
    )[expenseId];

    final user = ref.read(appUserProvider);

    if (receipt == null ||
        user == null ||
        receipt.uploadedBy != user.email) {
      imageBytes = null;
      fileName = '';
    } else {
      imageBytes = receipt.bytes;
      fileName = receipt.fileName;
    }

    dirty = false;
  }

  // ================= MESSAGE =================

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }

  bool sameUser() {
    final user = ref.read(appUserProvider);

    return user != null &&
        user.email == initialUserEmail;
  }

  // ================= PICK IMAGE =================

  Future<void> pickImage(
    ImageSource source,
  ) async {
    if (loading || !sameUser()) return;

    setState(() {
      loading = true;
    });

    try {
      final XFile? image = await picker.pickImage(
        source: source,

        maxWidth: 1600,

        maxHeight: 1600,

        imageQuality: 80,
      );

      if (image == null ||
          !mounted ||
          !sameUser()) {
        return;
      }

      final size = await image.length();

      if (!mounted || !sameUser()) return;

      if (size > maxImageSize) {
        message(
          'Image is too large. '
          'Please select an image under 5 MB.',
        );

        return;
      }

      final bytes = await image.readAsBytes();

      if (!mounted || !sameUser()) return;

      if (bytes.isEmpty ||
          bytes.length > maxImageSize) {
        message('Invalid or oversized image');
        return;
      }

      // Check that Flutter can decode the image.

      final decoded = await decodeImageFromList(
        bytes,
      );

      decoded.dispose();

      if (!mounted || !sameUser()) return;

      setState(() {
        imageBytes = bytes;

        fileName = image.name;

        dirty = true;
      });

      message(
        'Receipt image selected successfully',
      );

    } catch (_) {
      if (!mounted) return;

      message(
        source == ImageSource.camera
            ? 'Camera unavailable. '
              'Try selecting an image from the gallery.'
            : 'Unable to open this image. '
              'Try a JPG or PNG file.',
      );

    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ================= CLEAR IMAGE PREVIEW =================

  void clearImage() {
    setState(() {
      imageBytes = null;

      fileName = '';

      dirty = true;
    });
  }

  // ================= SAVE RECEIPT =================

  void saveReceipt() {
    if (loading || !sameUser()) return;

    final user = ref.read(appUserProvider);

    final expenseId = selectedExpenseId;

    final bytes = imageBytes;

    if (user == null) {
      message('Please log in first');
      return;
    }

    if (expenseId == null) {
      message('Please select an expense');
      return;
    }

    if (bytes == null) {
      message('Please select a receipt image');
      return;
    }

    final expense = ref.read(
      expensesProvider,
    ).where(
      (e) => e.id == expenseId,
    ).firstOrNull;

    if (expense == null ||
        expense.payer != user.memberKey) {
      message(
        'Only the expense payer can attach a receipt',
      );

      return;
    }

    final existing =
        ref.read(receiptsProvider)[expenseId];

    if (existing != null &&
        existing.uploadedBy != user.email) {
      message(
        'You cannot replace another user\'s receipt',
      );

      return;
    }

    ref.read(receiptsProvider.notifier)
        .attachReceipt(
      expenseId: expenseId,

      fileName: fileName,

      bytes: bytes,

      uploadedBy: user.email,
    );

    setState(() {
      dirty = false;
    });

    message('Receipt attached successfully');
  }

  // ================= DELETE SAVED RECEIPT =================

  Future<void> deleteReceipt() async {
    if (loading || !sameUser()) return;

    final expenseId = selectedExpenseId;

    final user = ref.read(appUserProvider);

    if (expenseId == null || user == null) {
      return;
    }

    final receipt =
        ref.read(receiptsProvider)[expenseId];

    if (receipt == null ||
        receipt.uploadedBy != user.email) {
      message('No receipt available to remove');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Receipt?'),

        content: const Text(
          'The receipt image will be removed '
          'from this expense. The expense amount '
          'will remain unchanged.',
        ),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(
                  dialogContext,
                  false,
                ),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () =>
                Navigator.pop(
                  dialogContext,
                  true,
                ),

            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted ||
        confirmed != true ||
        !sameUser()) {
      return;
    }

    final currentReceipt =
        ref.read(receiptsProvider)[expenseId];

    if (!identical(currentReceipt, receipt)) {
      message('Receipt information has changed');
      return;
    }

    ref.read(receiptsProvider.notifier)
        .removeReceipt(expenseId);

    if (selectedExpenseId == expenseId) {
      setState(() {
        imageBytes = null;

        fileName = '';

        dirty = false;
      });
    }

    message('Receipt removed successfully');
  }

  // ================= FULL SCREEN PREVIEW =================

  void previewImage() {
    final bytes = imageBytes;

    if (bytes == null) return;

    showDialog<void>(
      context: context,

      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Row(
              children: [
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(16),

                    child: Text(
                      'Receipt Preview',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                IconButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),

                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            Flexible(
              child: InteractiveViewer(
                minScale: 0.5,

                maxScale: 5,

                child: Image.memory(
                  bytes,

                  fit: BoxFit.contain,
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ================= HEADER =================

  Widget overviewCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF12365B),
            Color(0xFF245B91),
          ],

          begin: Alignment.topLeft,

          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(24),
      ),

      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.document_scanner_outlined,

            color: Colors.white,

            size: 40,
          ),

          SizedBox(height: 16),

          Text(
            'Receipt Manager',

            style: TextStyle(
              color: Colors.white,

              fontSize: 24,

              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 8),

          Text(
            'Capture, upload and attach receipts '
            'to your expenses.',

            style: TextStyle(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // ================= IMAGE PICKER BUTTON =================

  Widget pickerButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback action,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),

        leading: CircleAvatar(
          radius: 25,

          backgroundColor: colors.primaryContainer,

          child: Icon(
            icon,

            color: colors.onPrimaryContainer,

            size: 26,
          ),
        ),

        title: Text(
          title,

          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Text(subtitle),

        trailing: const Icon(
          Icons.chevron_right,
        ),

        onTap: loading ? null : action,
      ),
    );
  }

  // ================= RECEIPT PREVIEW =================

  Widget imagePreview() {
    final colors = Theme.of(context).colorScheme;

    final bytes = imageBytes;

    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(32),

        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (bytes == null) {
      return Container(
        width: double.infinity,

        padding: const EdgeInsets.all(30),

        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,

          borderRadius: BorderRadius.circular(20),

          border: Border.all(
            color: colors.outlineVariant,
          ),
        ),

        child: Column(
          children: [
            Icon(
              Icons.image_outlined,

              size: 64,

              color: colors.outline,
            ),

            const SizedBox(height: 16),

            const Text(
              'No Receipt Selected',

              style: TextStyle(
                fontSize: 17,

                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Capture a photo or choose an image '
              'from your gallery.',

              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          InkWell(
            onTap: previewImage,

            child: Container(
              width: double.infinity,

              height: 280,

              color: colors.surfaceContainerHighest,

              child: Image.memory(
                bytes,

                fit: BoxFit.contain,

                errorBuilder: (
                  context,
                  error,
                  stackTrace,
                ) {
                  return const Center(
                    child: Text(
                      'Unable to display image',
                    ),
                  );
                },
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  fileName,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  '${(bytes.length / 1024)
                      .toStringAsFixed(2)} KB',
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: previewImage,

                        icon: const Icon(
                          Icons.zoom_in,
                        ),

                        label: const Text('Preview'),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: clearImage,

                        icon: const Icon(
                          Icons.close,
                        ),

                        label: const Text('Clear'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= SAVED RECEIPT INFORMATION =================

  Widget savedReceiptCard(Receipt receipt) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.primaryContainer,

      child: ListTile(
        leading: Icon(
          Icons.check_circle_outline,

          color: colors.onPrimaryContainer,
        ),

        title: Text(
          'Receipt Attached',

          style: TextStyle(
            color: colors.onPrimaryContainer,

            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Text(
          '${receipt.fileName}\n'
          '${receipt.sizeInKB.toStringAsFixed(2)} KB',

          style: TextStyle(
            color: colors.onPrimaryContainer,
          ),
        ),

        trailing: IconButton(
          tooltip: 'Remove saved receipt',

          onPressed: loading ? null : deleteReceipt,

          icon: Icon(
            Icons.delete_outline,

            color: colors.error,
          ),
        ),
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final expenses = ref.watch(expensesProvider);

    final groups = ref.watch(groupsProvider);

    final receipts = ref.watch(receiptsProvider);

    if (user == null ||
        user.email != initialUserEmail) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Receipt Manager'),
        ),

        body: ScreenBody(
          children: [
            const SizedBox(height: 40),

            const Icon(
              Icons.lock_outline,

              size: 60,
            ),

            const SizedBox(height: 16),

            const Text(
              'Please sign in to manage receipts',

              textAlign: TextAlign.center,
            ),

            PrimaryButton(
              label: 'Go to Login',

              onPressed: () => context.go('/'),
            ),
          ],
        ),
      );
    }

    // Only allow users to attach receipts
    // to expenses they paid for.

    final myExpenses = expenses.where(
      (expense) =>
          expense.payer == user.memberKey &&
          (receipts[expense.id] == null ||
           receipts[expense.id]!.uploadedBy ==
               user.email),
    ).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));

    final validExpense = myExpenses.any(
      (expense) => expense.id == selectedExpenseId,
    );

    final savedReceipt = validExpense
        ? receipts[selectedExpenseId]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Manager'),
      ),

      body: ScreenBody(
        children: [
          overviewCard(),

          const SizedBox(height: 20),

          // ================= EXPENSE SELECTION =================

          const SectionTitle(
            title: 'Select Expense',
          ),

          if (myExpenses.isEmpty)
            const AppCard(
              title: 'No Available Expenses',

              subtitle:
                  'Create an expense with yourself '
                  'as the payer before attaching '
                  'a receipt.',

              icon: Icons.receipt_long_outlined,
            )

          else
            DropdownButtonFormField<int>(
              key: ValueKey(selectedExpenseId),

              initialValue: validExpense
                  ? selectedExpenseId
                  : null,

              isExpanded: true,

              decoration: InputDecoration(
                labelText: 'Choose expense',

                prefixIcon: const Icon(
                  Icons.receipt_long_outlined,
                ),

                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(16),
                ),
              ),

              items: myExpenses.map((expense) {
                final group = groups.where(
                  (g) => g.id == expense.groupId,
                ).firstOrNull;

                return DropdownMenuItem<int>(
                  value: expense.id,

                  child: Text(
                    '${expense.title} - '
                    '${expense.amount} '
                    '(${group?.name ?? "Group"})',

                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),

              onChanged: loading
                  ? null
                  : (value) async {
                      if (value == null) return;

                      if (dirty) {
                        final confirmed =
                            await showDialog<bool>(
                          context: context,

                          builder: (dialogContext) =>
                              AlertDialog(
                            title: const Text(
                              'Discard Unsaved Image?',
                            ),

                            content: const Text(
                              'Changing expenses will '
                              'discard the unsaved preview.',
                            ),

                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(
                                      dialogContext,
                                      false,
                                    ),

                                child: const Text(
                                  'Cancel',
                                ),
                              ),

                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(
                                      dialogContext,
                                      true,
                                    ),

                                child: const Text(
                                  'Discard',
                                ),
                              ),
                            ],
                          ),
                        );

                        if (!mounted ||
                            confirmed != true ||
                            !sameUser()) {
                          setState(() {});
                          return;
                        }
                      }

                      if (!mounted ||
                          !sameUser()) {
                        return;
                      }

                      setState(() {
                        selectedExpenseId = value;

                        loadReceipt(value);
                      });
                    },
            ),

          const SizedBox(height: 20),

          // ================= EXISTING RECEIPT =================

          if (savedReceipt != null) ...[
            savedReceiptCard(savedReceipt),

            const SizedBox(height: 16),
          ],

          // ================= IMAGE SOURCE =================

          const SectionTitle(
            title: 'Add Receipt Image',
          ),

          pickerButton(
            title: 'Take Photo',

            subtitle: kIsWeb
                ? 'Camera availability depends on browser'
                : 'Capture a receipt using your camera',

            icon: Icons.camera_alt_outlined,

            action: () => pickImage(
              ImageSource.camera,
            ),
          ),

          pickerButton(
            title: 'Choose from Gallery',

            subtitle: 'Select an existing receipt image',

            icon: Icons.photo_library_outlined,

            action: () => pickImage(
              ImageSource.gallery,
            ),
          ),

          const SizedBox(height: 20),

          // ================= IMAGE PREVIEW =================

          const SectionTitle(
            title: 'Receipt Preview',
          ),

          imagePreview(),

          const SizedBox(height: 20),

          // ================= SAVE BUTTON =================

          SizedBox(
            width: double.infinity,

            child: FilledButton.icon(
              onPressed:
                  loading ||
                  imageBytes == null ||
                  !validExpense ||
                  !dirty
                      ? null
                      : saveReceipt,

              icon: const Icon(
                Icons.attach_file,
              ),

              label: const Text(
                'Attach Receipt to Expense',
              ),
            ),
          ),

          if (savedReceipt != null) ...[
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () {
                        context.push(
                          '/detail/$selectedExpenseId',
                        );
                      },

                icon: const Icon(
                  Icons.receipt_long_outlined,
                ),

                label: const Text('View Expense'),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // ================= RECEIPT INFORMATION =================

          const AppCard(
            title: 'Image Requirements',

            subtitle:
                'Choose a clear receipt image, '
                'preferably JPG or PNG. '
                'Maximum image size is 5 MB.',

            icon: Icons.info_outline,
          ),

          const SizedBox(height: 12),

          const AppCard(
            title: 'Temporary Receipt Storage',

            subtitle:
                'Receipts are currently stored in '
                'application memory. Use sample receipts '
                'without sensitive information. '
                'Permanent storage will be added later.',

            icon: Icons.cloud_off_outlined,
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
