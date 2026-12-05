import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/common.dart';
import 'group_details_screen.dart';
import 'my_groups_screen.dart';

/// Design screens 4 ("Request sent") and 9 ("Group created").
class SuccessScreen extends StatelessWidget {
  const SuccessScreen({
    super.key,
    required this.title,
    required this.message,
    this.status,
    required this.primaryLabel,
    required this.onPrimary,
  });
  final String title;
  final String message;
  final String? status;
  final String primaryLabel;
  final void Function(BuildContext) onPrimary;

  factory SuccessScreen.requestSent(String groupName) => SuccessScreen(
    title: 'Request sent',
    message:
        'The admin of $groupName will review it. You will see the answer in My groups.',
    status: 'PENDING',
    primaryLabel: 'View my groups',
    onPrimary: (c) => Navigator.of(c).pushReplacement(
      MaterialPageRoute(builder: (_) => const MyGroupsScreen(initialTab: 1)),
    ),
  );

  factory SuccessScreen.groupCreated(
    String groupId,
    String groupName,
  ) => SuccessScreen(
    title: 'Group created',
    message:
        '$groupName is live. Students can now find it and send join requests.',
    primaryLabel: 'View group',
    onPrimary: (c) => Navigator.of(c).pushReplacement(
      MaterialPageRoute(builder: (_) => GroupDetailsScreen(groupId: groupId)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    color: AppColors.teal,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 56,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              if (status != null) ...[
                const SizedBox(height: 18),
                Center(child: Pill.status(status!)),
              ],
              const Spacer(flex: 2),
              FilledButton(
                onPressed: () => onPrimary(context),
                child: Text(primaryLabel),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Keep browsing'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
