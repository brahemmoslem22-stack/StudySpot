import 'package:material_ui/material_ui.dart';

import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/conversations_screen.dart';
import '../friends/friends_screen.dart';
import '../groups/my_groups_screen.dart';
import '../materials/my_uploads_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final u = session.user;
        if (u == null) return const SizedBox.shrink();
        Widget item(IconData icon, String label, Widget screen) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
                child: Row(children: [
                  Icon(icon, color: AppColors.blue),
                  const SizedBox(width: 14),
                  Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ]),
              ),
            );
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(24), children: [
              Row(children: [
                InitialsAvatar(u.fullName, size: 76, circle: true),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    Text(u.isOwner ? 'Spot owner' : (u.subtitle.isEmpty ? 'Student' : u.subtitle), style: const TextStyle(color: AppColors.muted)),
                    if (u.email != null) Text(u.email!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ]),
                ),
              ]),
              if (u.bio.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: Text(u.bio)),
              const SizedBox(height: 24),
              item(Icons.edit_outlined, 'Edit my profile', const EditProfileScreen()),
              if (!u.isOwner) ...[
                item(Icons.chat_bubble_outline, 'Messages', const ConversationsScreen()),
                item(Icons.people_outline, 'Friends', const FriendsScreen()),
                item(Icons.groups_outlined, 'My groups', const MyGroupsScreen()),
                item(Icons.upload_file, 'My uploads', const MyUploadsScreen()),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => session.logout(),
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ]),
          ),
        );
      },
    );
  }
}
