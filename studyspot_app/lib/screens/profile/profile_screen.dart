import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/conversations_screen.dart';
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
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => screen)),
            child: Row(
              children: [
                Icon(icon, color: AppColors.blue),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        );
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Row(
                  children: [
                    InitialsAvatar(u.fullName, size: 76, circle: true),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.fullName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            u.isOwner
                                ? 'Spot owner'
                                : (u.subtitle.isEmpty ? 'Student' : u.subtitle),
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          if (u.email != null)
                            Text(
                              u.email!,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (u.bio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(u.bio),
                  ),
                const SizedBox(height: 24),
                item(
                  Icons.edit_outlined,
                  'Edit my profile',
                  const EditProfileScreen(),
                ),
                if (!u.isOwner) ...[
                  item(
                    Icons.chat_bubble_outline,
                    'Messages',
                    const ConversationsScreen(),
                  ),
                  item(
                    Icons.groups_outlined,
                    'My groups',
                    const MyGroupsScreen(),
                  ),
                  item(
                    Icons.upload_file,
                    'My uploads',
                    const MyUploadsScreen(),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => session.logout(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Log out'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.errorText,
                  ),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => const _DeleteAccountDialog(),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Delete my account'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Asks for the password, then deletes the account for good and logs out.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();
  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.post('/users/me/delete', {'password': _password.text});
      if (!mounted) return;
      Navigator.of(context).pop();
      await session.logout();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = session.user?.isOwner ?? false;
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            owner
                ? 'This cannot be undone. Your profile is deleted and your spots stay in the app without an owner.'
                : 'This cannot be undone. Your profile, friends, private chats, uploaded documents and the groups you created are deleted.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Your password'),
            onSubmitted: (_) => _busy ? null : _delete(),
          ),
          FieldError(_error),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
          onPressed: _busy ? null : _delete,
          child: Text(_busy ? 'Deleting…' : 'Delete for good'),
        ),
      ],
    );
  }
}
