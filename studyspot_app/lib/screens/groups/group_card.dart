import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Group card from the "Find a group" design.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group, this.onTap, this.trailing});
  final StudyGroup group;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InitialsAvatar(group.name),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Pill.specialty(group.specialty),
                    Pill.level(group.level),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.people_outline,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${group.memberCount}/${group.maxMembers}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      group.isOnline
                          ? Icons.videocam_outlined
                          : Icons.place_outlined,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        group.isOnline ? 'Online' : group.meetingPlace,
                        style: const TextStyle(color: AppColors.muted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ??
              (group.match != null
                  ? Pill.match(group.match!)
                  : const SizedBox.shrink()),
        ],
      ),
    );
  }
}
