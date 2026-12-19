import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/location_provider.dart';
import '../../data/providers.dart';
import '../../data/expense.dart';

import '../widgets/screen_body.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final int? groupId, editId;

  const AddExpenseScreen({super.key, this.groupId, this.editId});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final form = GlobalKey<FormState>();

  final title = TextEditingController();
  final amount = TextEditingController();

  int? groupId;

  String currency = 'PKR';
  String payer = '';
  String splitType = 'Equal';

  Set<String> selected = {};

  final customValues = <String, String>{};
  final percentages = <String, String>{};

  Expense? original;

  // ================= GPS LOCATION =================

  double? latitude;
  double? longitude;
  double? locationAccuracy;
  DateTime? locationCapturedAt;

  bool locationLoading = false;
  String? locationError;

  final currencies = ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR'];

  // ================= INITIALIZATION =================

  @override
  void initState() {
    super.initState();

    final expenses = ref.read(expensesProvider);
    final groups = ref.read(groupsProvider).where((g) => g.adminUid == ref.read(appUserProvider)?.uid).toList();

    original = expenses.where((e) => e.id == widget.editId).firstOrNull;

    // Restore the location already saved with this expense.
    latitude = original?.latitude;
    longitude = original?.longitude;
    locationAccuracy = original?.locationAccuracy;
    locationCapturedAt = original?.locationCapturedAt;

    if (groups.isEmpty) return;

    final requestedId = original?.groupId ?? widget.groupId;

    final group =
        groups.where((g) => g.id == requestedId).firstOrNull ?? groups.first;

    groupId = group.id;

    selected = (original?.people ?? group.people).toSet();

    payer = original?.payer ?? defaultPayer(group);

    currency = original?.currency ?? 'PKR';

    splitType = original?.splitType ?? 'Equal';

    title.text = original?.title ?? '';

    amount.text = original == null ? '' : money(original!.cents);

    if (!currencies.contains(currency)) {
      currencies.add(currency);
    }

    if (original != null) {
      for (final entry in original!.shares.entries) {
        customValues[entry.key] = money(entry.value);
      }

      initializePercentages();
    }
  }

  // Select logged-in user as default payer
  String defaultPayer(ExpenseGroup group) {
    final user = ref.read(appUserProvider);

    final person = group.people
        .where((p) => p.toLowerCase() == user?.memberKey.toLowerCase())
        .firstOrNull;

    return person ?? (group.people.isNotEmpty ? group.people.first : '');
  }

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    super.dispose();
  }

  // ================= MONEY HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  // Convert decimal input into integer cents
  int? parseCents(String input) {
    final value = input.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
      return null;
    }

    final number = double.tryParse(value);

    if (number == null ||
        !number.isFinite ||
        number < 0 ||
        number > 1000000000) {
      return null;
    }

    return (number * 100).round();
  }

  int get totalCents => parseCents(amount.text) ?? 0;

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ================= DETECT GPS LOCATION =================

  Future<void> detectExpenseLocation() async {
    if (locationLoading) return;

    setState(() {
      locationLoading = true;
      locationError = null;
    });

    try {
      final position = await ref
          .read(locationServiceProvider)
          .getCurrentLocation();

      if (!mounted) return;

      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;
        locationAccuracy = position.accuracy;
        locationCapturedAt = position.timestamp;
      });

      message('Location detected successfully');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        locationError = error.toString().replaceFirst('Exception: ', '');
      });

      message(locationError!);
    } finally {
      if (mounted) {
        setState(() {
          locationLoading = false;
        });
      }
    }
  }

  // Remove attached location
  void clearExpenseLocation() {
    setState(() {
      latitude = null;
      longitude = null;
      locationAccuracy = null;
      locationCapturedAt = null;
      locationError = null;
    });
  }

  // ================= EQUAL SPLIT =================

  Map<String, int> equalShares() {
    final result = <String, int>{};

    if (selected.isEmpty) return result;

    final people = selected.toList();

    final base = totalCents ~/ people.length;
    final remainder = totalCents % people.length;

    for (int i = 0; i < people.length; i++) {
      result[people[i]] = base + (i < remainder ? 1 : 0);
    }

    return result;
  }

  // ================= CUSTOM SPLIT =================

  Map<String, int> calculateCustomShares() {
    final result = <String, int>{};

    for (final person in selected) {
      result[person] = parseCents(customValues[person] ?? '') ?? 0;
    }

    return result;
  }

  void initializeCustom() {
    final shares = equalShares();

    customValues.clear();

    for (final entry in shares.entries) {
      customValues[entry.key] = money(entry.value);
    }
  }

  // ================= PERCENTAGE SPLIT =================

  void initializePercentages() {
    percentages.clear();

    if (selected.isEmpty) return;

    final people = selected.toList();

    // Restore percentages approximately from saved shares
    if (original != null &&
        original!.splitType == 'Percentage' &&
        original!.cents > 0 &&
        selected.length == original!.people.length &&
        selected.containsAll(original!.people)) {
      final units = <String, int>{};
      final fractions = <String, int>{};

      int assigned = 0;

      for (final person in people) {
        final numerator = original!.shareFor(person) * 10000;

        units[person] = numerator ~/ original!.cents;

        fractions[person] = numerator % original!.cents;

        assigned += units[person]!;
      }

      final order = [...people]
        ..sort((a, b) => fractions[b]!.compareTo(fractions[a]!));

      final remaining = 10000 - assigned;

      for (int i = 0; i < remaining; i++) {
        final person = order[i % order.length];

        units[person] = units[person]! + 1;
      }

      for (final person in people) {
        percentages[person] = money(units[person]!);
      }

      return;
    }

    // Default to equally divided percentages
    final base = 10000 ~/ people.length;
    final remainder = 10000 % people.length;

    for (int i = 0; i < people.length; i++) {
      final units = base + (i < remainder ? 1 : 0);

      percentages[people[i]] = money(units);
    }
  }

  int percentageTotal() {
    int total = 0;

    for (final person in selected) {
      total += parseCents(percentages[person] ?? '') ?? 0;
    }

    return total;
  }

  Map<String, int> calculatePercentageShares() {
    final result = <String, int>{};
    final remainders = <String, int>{};

    if (selected.isEmpty) return result;

    int allocated = 0;

    for (final person in selected) {
      final percent = parseCents(percentages[person] ?? '') ?? 0;

      final numerator = totalCents * percent;

      final share = numerator ~/ 10000;

      result[person] = share;

      remainders[person] = numerator % 10000;

      allocated += share;
    }

    // Distribute rounding differences fairly
    if (percentageTotal() == 10000) {
      final order = selected.toList()
        ..sort((a, b) => remainders[b]!.compareTo(remainders[a]!));

      final remaining = totalCents - allocated;

      for (int i = 0; i < remaining; i++) {
        final person = order[i % order.length];

        result[person] = result[person]! + 1;
      }
    }

    return result;
  }

  // ================= CURRENT SHARES =================

  Map<String, int> currentShares() {
    if (splitType == 'Custom') {
      return calculateCustomShares();
    }

    if (splitType == 'Percentage') {
      return calculatePercentageShares();
    }

    return equalShares();
  }

  // ================= CHANGE SPLIT METHOD =================

  void changeSplit(String method) {
    if (method == splitType) return;

    setState(() {
      splitType = method;

      if (method == 'Custom' && customValues.isEmpty) {
        initializeCustom();
      }

      if (method == 'Percentage' && percentages.isEmpty) {
        initializePercentages();
      }
    });
  }

  // ================= CHANGE GROUP =================

  void changeGroup(ExpenseGroup group) {
    setState(() {
      groupId = group.id;

      payer = defaultPayer(group);

      selected = group.people.toSet();

      customValues.clear();
      percentages.clear();

      if (splitType == 'Custom') {
        initializeCustom();
      }

      if (splitType == 'Percentage') {
        initializePercentages();
      }
    });
  }

  // ================= SELECT PARTICIPANTS =================

  void changeParticipant(String person, bool checked) {
    setState(() {
      if (checked) {
        selected.add(person);

        customValues.putIfAbsent(person, () => '0.00');

        percentages.putIfAbsent(person, () => '0.00');
      } else {
        selected.remove(person);
      }
    });
  }

  // ================= VALIDATION =================

  String? validateSplit() {
    if (selected.isEmpty) {
      return 'Select at least one participant';
    }

    if (splitType == 'Custom') {
      for (final person in selected) {
        final value = parseCents(customValues[person] ?? '');

        if (value == null) {
          return 'Enter a valid amount for $person';
        }
      }

      final assigned = calculateCustomShares().values.fold<int>(
        0,
        (sum, value) => sum + value,
      );

      if (assigned != totalCents) {
        return 'Individual shares must equal '
            'the total expense amount';
      }
    }

    if (splitType == 'Percentage') {
      for (final person in selected) {
        final percent = parseCents(percentages[person] ?? '');

        if (percent == null || percent > 10000) {
          return 'Enter a valid percentage for $person';
        }
      }

      if (percentageTotal() != 10000) {
        return 'Total percentages must equal 100%';
      }
    }

    return null;
  }

  // ================= SAVE EXPENSE =================

  bool saving = false;

  Future<void> save({bool attachReceipt = false}) async {
    if (saving) return;
    if (!form.currentState!.validate()) return;

    if (groupId == null) {
      message('Please select a group');
      return;
    }

    if (payer.isEmpty) {
      message('Please select who paid');
      return;
    }

    final error = validateSplit();

    if (error != null) {
      message(error);
      return;
    }

    final shares = currentShares();

    final notifier = ref.read(expensesProvider.notifier);

    final user = ref.read(appUserProvider);

    if (attachReceipt && (user == null || payer != user.memberKey)) {
      message('Only the expense payer can attach receipts');
      return;
    }

    if (original != null && !notifier.canModifyExpense(original!.id)) {
      message('This expense is protected by active payments');
      return;
    }

    int? savedId = original?.id;
    setState(() => saving = true);

    try {
      if (original == null) {
        savedId = await notifier.add(
          groupId!,
          title.text.trim(),
          totalCents,
          currency,
          payer,
          selected.toList(),

          splitType: splitType,
          customShares: splitType == 'Equal' ? const {} : shares,
          latitude: latitude,
          longitude: longitude,
          locationAccuracy: locationAccuracy,
          locationCapturedAt: locationCapturedAt,
        );
      } else {
        await notifier.update(
          Expense(
            original!.id,
            groupId!,
            title.text.trim(),
            totalCents,
            currency,
            payer,
            List.unmodifiable(selected),

            settled: original!.settled,

            splitType: splitType,

            customShares: splitType == 'Equal'
                ? const {}
                : Map.unmodifiable(shares),
            latitude: latitude,
            longitude: longitude,
            locationAccuracy: locationAccuracy,
            locationCapturedAt: locationCapturedAt,
          ),
        );
      }
    } catch (error) {
      if (mounted) message('Could not save expense: $error');
      return;
    } finally {
      if (mounted) setState(() => saving = false);
    }
    if (!mounted) return;

    message(
      original == null
          ? 'Expense added successfully'
          : 'Expense updated successfully',
    );

    if (attachReceipt) {
      if (savedId != null) {
        context.pushReplacement('/receipt/$savedId');
        return;
      }

      message('Expense saved. Attach its receipt from Home.');
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  // ================= GPS LOCATION CARD =================

  Widget locationCard() {
    final hasLocation = latitude != null && longitude != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 26),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Attach Current Location',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                if (hasLocation)
                  const Icon(Icons.check_circle, color: Colors.green),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              hasLocation ? 'A GPS location is attached to this expense.' : 'No location attached. You can add one using your device GPS.',
            ),
            if (hasLocation) ...[
              const SizedBox(height: 12),
              Text('Latitude: ${latitude!.toStringAsFixed(6)}'),
              Text('Longitude: ${longitude!.toStringAsFixed(6)}'),
              if (locationAccuracy != null)
                Text(
                  'Accuracy: ${locationAccuracy!.toStringAsFixed(1)} metres',
                ),
              if (locationCapturedAt != null)
                Text(
                  'Captured: ${locationCapturedAt!.toLocal()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
            if (locationError != null) ...[
              const SizedBox(height: 8),
              Text(
                locationError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: locationLoading ? null : detectExpenseLocation,
                icon: locationLoading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(
                  locationLoading
                      ? 'Detecting Location...'
                      : hasLocation
                      ? 'Refresh Location'
                      : 'Detect Current Location',
                ),
              ),
            ),
            if (hasLocation)
              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: clearExpenseLocation,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove Location'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================= AMOUNT CARD =================

  Widget amountCard() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12365B), Color(0xFF245B91)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Total Expense Amount',

            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),

          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),

                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currency,

                    dropdownColor: const Color(0xFF245B91),

                    iconEnabledColor: Colors.white,

                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),

                    items: currencies
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),

                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          currency = value;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: TextFormField(
                  controller: amount,

                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),

                  decoration: InputDecoration(
                    hintText: '0.00',

                    hintStyle: const TextStyle(color: Colors.white54),

                    filled: true,
                    fillColor: Colors.white12,

                    errorStyle: const TextStyle(color: Color(0xFFFFB4AB)),

                    errorMaxLines: 3,

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),

                  validator: (value) {
                    final cents = parseCents(value ?? '');

                    if (cents == null || cents <= 0) {
                      return 'Enter a positive amount '
                          'with up to 2 decimals';
                    }

                    return null;
                  },

                  onChanged: (_) {
                    setState(() {});
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Text(
            'Enter the full amount paid',

            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ================= PARTICIPANT CARD =================

  Widget participantCard(
    String person,
    String userName,
    Map<String, int> shares,
  ) {
    final checked = selected.contains(person);
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),

        child: Column(
          children: [
            Row(
              children: [
                Checkbox(
                  value: checked,

                  onChanged: (value) {
                    changeParticipant(person, value ?? false);
                  },
                ),

                CircleAvatar(
                  backgroundColor: colors.primaryContainer,

                  child: Text(person.isEmpty ? '?' : person[0].toUpperCase()),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        person == userName ? '$person (You)' : person,

                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),

                      Text(
                        payer == person ? 'Paid the expense' : 'Group member',

                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                if (checked && splitType == 'Equal')
                  Text(
                    '$currency '
                    '${money(shares[person] ?? 0)}',

                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),

            if (checked && splitType != 'Equal')
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),

                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('$groupId-$splitType-$person'),

                        initialValue: splitType == 'Custom'
                            ? customValues[person] ?? '0.00'
                            : percentages[person] ?? '0.00',

                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),

                        decoration: InputDecoration(
                          labelText: splitType == 'Custom'
                              ? 'Individual amount'
                              : 'Percentage',

                          suffixText: splitType == 'Custom' ? currency : '%',
                        ),

                        onChanged: (value) {
                          setState(() {
                            if (splitType == 'Custom') {
                              customValues[person] = value;
                            } else {
                              percentages[person] = value;
                            }
                          });
                        },
                      ),
                    ),

                    if (splitType == 'Percentage') ...[
                      const SizedBox(width: 12),

                      Text(
                        '$currency '
                        '${money(shares[person] ?? 0)}',

                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================= SUMMARY ROW =================

  Widget summaryRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: Row(
        children: [
          Expanded(child: Text(label)),

          Text(
            value,

            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  // ================= SPLIT SUMMARY =================

  Widget splitSummary(Map<String, int> shares) {
    final colors = Theme.of(context).colorScheme;

    final assigned = shares.values.fold<int>(0, (sum, value) => sum + value);

    final remaining = totalCents - assigned;

    final valid = totalCents > 0 && validateSplit() == null;

    return Card(
      color: colors.surfaceContainerHighest,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Split Summary',

              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 12),

            summaryRow('Total expense', '$currency ${money(totalCents)}'),

            summaryRow('Participants', '${selected.length}'),

            summaryRow('Split method', splitType),

            const Divider(),

            summaryRow('Total assigned', '$currency ${money(assigned)}'),

            summaryRow(
              'Remaining amount',
              '$currency ${money(remaining)}',

              color: remaining == 0 ? const Color(0xFF16A34A) : colors.error,
            ),

            if (splitType == 'Percentage')
              summaryRow(
                'Total percentage',
                '${money(percentageTotal())}%',

                color: percentageTotal() == 10000
                    ? const Color(0xFF16A34A)
                    : colors.error,
              ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  valid ? Icons.check_circle_outline : Icons.info_outline,

                  color: valid ? const Color(0xFF16A34A) : colors.error,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    valid
                        ? 'Expense is correctly divided'
                        : 'Complete the expense and split amounts',

                    style: TextStyle(
                      color: valid ? const Color(0xFF16A34A) : colors.error,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    final groups = ref.watch(groupsProvider).where((g) => g.adminUid == user?.uid).toList();

    final userName = user?.memberKey ?? '';

    final group = groups.where((g) => g.id == groupId).firstOrNull;

    final editing = widget.editId != null;

    // Expense not found
    if (editing && original == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Expense')),

        body: const Center(child: Text('Expense not found')),
      );
    }

    // No available group
    if (group == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Expense')),

        body: ScreenBody(
          children: [
            const SizedBox(height: 40),

            const Icon(Icons.groups_outlined, size: 65),

            const Center(child: Text('Create or select a group first')),

            PrimaryButton(
              label: 'Create Group',

              onPressed: () => context.push('/create'),
            ),

            if (groups.isNotEmpty)
              OutlinedButton(
                onPressed: () => context.go('/group'),

                child: const Text('View Groups'),
              ),
          ],
        ),
      );
    }

    // Preserve former members in existing expenses
    final participants = <String>{
      ...group.people,
      if (original?.groupId == group.id) ...original!.people,
      if (original?.groupId == group.id) original!.payer,
    }.toList();

    final shares = currentShares();

    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit Expense' : 'Add Expense')),

      body: Form(
        key: form,

        child: ScreenBody(
          children: [
            // AMOUNT

            amountCard(),

            const SizedBox(height: 16),

            // EXPENSE INFORMATION
            const SectionTitle(title: 'Expense Information'),

            TextFormField(
              controller: title,

              textCapitalization: TextCapitalization.sentences,

              decoration: const InputDecoration(
                labelText: 'Expense Name',
                hintText: 'e.g. Dinner with friends',

                prefixIcon: Icon(Icons.receipt_long_outlined),
              ),

              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an expense name';
                }

                return null;
              },
            ),

            DropdownButtonFormField<int>(
              initialValue: groupId,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Group',

                prefixIcon: Icon(Icons.groups_outlined),
              ),

              items: groups
                  .map(
                    (g) => DropdownMenuItem(
                      value: g.id,

                      child: Text(g.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),

              onChanged: editing
                  ? null
                  : (value) {
                      if (value != null) {
                        final newGroup = groups.firstWhere(
                          (g) => g.id == value,
                        );

                        changeGroup(newGroup);
                      }
                    },
            ),

            DropdownButtonFormField<String>(
              key: ValueKey('payer-$groupId'),

              initialValue: participants.contains(payer) ? payer : null,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Paid By',

                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),

              items: participants
                  .map(
                    (person) => DropdownMenuItem(
                      value: person,

                      child: Text(
                        person == userName ? '$person (You)' : person,
                      ),
                    ),
                  )
                  .toList(),

              validator: (value) =>
                  value == null || value.isEmpty ? 'Select who paid' : null,

              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    payer = value;
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            // SPLIT METHOD
            const SectionTitle(title: 'Split Method'),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              children: [
                for (final method in ['Equal', 'Custom', 'Percentage'])
                  ChoiceChip(
                    label: Text(method),

                    selected: splitType == method,

                    onSelected: (_) => changeSplit(method),
                  ),
              ],
            ),

            Text(
              splitType == 'Equal'
                  ? 'Divide the expense equally.'
                  : splitType == 'Custom'
                  ? 'Enter an amount for each person.'
                  : 'Assign a percentage to each person.',
            ),

            const SizedBox(height: 16),

            // PARTICIPANTS
            Row(
              children: [
                Expanded(
                  child: SectionTitle(
                    title: 'Participants (${selected.length})',
                  ),
                ),

                TextButton(
                  onPressed: () {
                    setState(() {
                      if (selected.length == participants.length) {
                        selected.clear();
                      } else {
                        selected = participants.toSet();

                        for (final person in selected) {
                          customValues.putIfAbsent(person, () => '0.00');

                          percentages.putIfAbsent(person, () => '0.00');
                        }
                      }
                    });
                  },

                  child: Text(
                    selected.length == participants.length
                        ? 'Clear All'
                        : 'Select All',
                  ),
                ),
              ],
            ),

            for (final person in participants)
              participantCard(person, userName, shares),

            const SizedBox(height: 16),

            // SUMMARY
            splitSummary(shares),

            const SizedBox(height: 16),

            // GPS LOCATION
            const SectionTitle(title: 'Expense Location'),
            locationCard(),

            const SizedBox(height: 16),

            // RECEIPT PLACEHOLDER
            const SectionTitle(title: 'Receipt Attachment'),

            Card(
              child: ListTile(
                leading: const Icon(Icons.camera_alt_outlined),

                title: Text(
                  editing ? 'Manage Receipt' : 'Save and Attach Receipt',
                ),

                subtitle: Text(
                  user != null && payer == userName
                      ? 'Save expense and open camera or gallery'
                      : 'Only the expense payer can attach receipts',
                ),

                trailing: const Icon(Icons.chevron_right),

                onTap: user == null || payer != userName
                    ? null
                    : saving ? null : () => save(attachReceipt: true),
              ),
            ),

            const SizedBox(height: 16),

            // SAVE BUTTON
            PrimaryButton(
              label: saving ? 'Saving...' : editing ? 'Update Expense' : 'Save Expense',

              onPressed: saving ? null : () => save(),
            ),

            const Center(
              child: Text(
                'Records shared expenses and debts.',
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
