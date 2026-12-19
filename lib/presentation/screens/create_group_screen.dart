
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../widgets/screen_body.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() =>
      _CreateGroupScreenState();
}

class _CreateGroupScreenState
    extends ConsumerState<CreateGroupScreen> {

  final form = GlobalKey<FormState>();

  final name = TextEditingController();
  final description = TextEditingController();
  final memberController = TextEditingController();

  final selected = <String>{};


  // Display initials
  String initials(String person) {
    final parts = person.trim().split(RegExp(r'\s+'));

    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'
          .toUpperCase();
    }

    return person.trim().isEmpty
        ? '?'
        : person.trim()[0].toUpperCase();
  }

  // Show a message
  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // Add a custom member
  void addMember(String creator) {
    final person = memberController.text.trim().toLowerCase();

    if (!person.contains('@') || person.contains('/')) {
      message('Please enter a registered email address');
      return;
    }

    if (person.toLowerCase() == creator.toLowerCase()) {
      message('You are already the group admin');
      return;
    }

    if (selected.any(
      (p) => p.toLowerCase() == person.toLowerCase(),
    )) {
      message('This member is already selected');
      return;
    }

    setState(() {
      selected.add(person);
      memberController.clear();
    });
  }

  // Create the group
  bool saving = false;

  Future<void> createGroup(String creator) async {
    if (saving) return;
    if (!form.currentState!.validate()) return;

    final user = ref.read(appUserProvider);

    if (user == null) {
      message('Please log in first');
      context.go('/');
      return;
    }

    if (selected.isEmpty) {
      message('Add at least one other member');
      return;
    }

    final people = [
      creator,
      ...selected.where(
        (p) => p.toLowerCase() != creator.toLowerCase(),
      ),
    ];

    final notifier = ref.read(groupsProvider.notifier);

    setState(() => saving = true);
    try {
      final groupId = await notifier.add(
        name.text.trim(), people, createdBy: creator,
        description: description.text.trim(),
      );
      if (!mounted) return;
      message('Group created successfully');
      context.go('/group/$groupId');
    } catch (error) {
      if (mounted) message('Could not create group: $error');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    memberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final creator = user?.memberKey ?? 'Guest';

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Group'),
      ),

      body: Form(
        key: form,

        child: ScreenBody(
          children: [

            // GROUP HEADER

            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.groups_rounded,
                  size: 48,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Create a New Group',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const Center(
              child: Text(
                'Share expenses with your friends.',
              ),
            ),

            const SizedBox(height: 24),

            // GROUP INFORMATION

            const SectionTitle(
              title: 'Group Information',
            ),

            TextFormField(
              controller: name,
              maxLength: 50,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g. University Friends',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Enter a group name';
                }

                if (v.trim().length < 2) {
                  return 'Enter at least 2 characters';
                }

                return null;
              },
            ),

            TextFormField(
              controller: description,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Group Description (Optional)',
                hintText: 'What is this group about?',
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),

            const SizedBox(height: 16),

            // GROUP ADMIN

            const SectionTitle(title: 'Group Admin'),

            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Text(initials(creator)),
                ),

                title: Text('$creator (You)'),

                subtitle: const Text(
                  'Group creator',
                ),

                trailing: Icon(
                  Icons.verified_user,
                  color: colors.primary,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ADD CUSTOM MEMBERS

            const SectionTitle(
              title: 'Add Members',
            ),

            const Text(
              'Enter the email address of a registered Expense Splitter user.',
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: memberController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Registered Email',
                      prefixIcon: Icon(
                        Icons.person_add_outlined,
                      ),
                    ),
                    onSubmitted: (_) =>
                        addMember(creator),
                  ),
                ),

                const SizedBox(width: 8),

                FilledButton.icon(
                  onPressed: () => addMember(creator),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // SELECTED MEMBERS

            SectionTitle(
              title:
                  'Selected Members (${selected.length})',
            ),

            if (selected.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'No additional members selected yet.',
                ),
              ),

            for (final person in selected)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(initials(person)),
                  ),

                  title: Text(person),

                  subtitle: const Text('Group member'),

                  trailing: IconButton(
                    tooltip: 'Remove member',
                    icon: const Icon(
                      Icons.person_remove_outlined,
                      color: Colors.red,
                    ),

                    onPressed: () {
                      setState(() {
                        selected.remove(person);
                      });
                    },
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // GROUP SUMMARY

            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.groups,
                      color: colors.onPrimaryContainer,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Members',
                            style: TextStyle(
                              color:
                                  colors.onPrimaryContainer,
                            ),
                          ),

                          Text(
                            '${selected.length + 1} members',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color:
                                  colors.onPrimaryContainer,
                            ),
                          ),

                          Text(
                            'Including you as admin',
                            style: TextStyle(
                              color:
                                  colors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // CREATE BUTTON

            PrimaryButton(
              label: saving ? 'Saving...' : 'Create Group',
              onPressed: saving ? null : () => createGroup(creator),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
