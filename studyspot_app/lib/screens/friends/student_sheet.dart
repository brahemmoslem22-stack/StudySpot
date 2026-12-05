import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';

/// Opens a private chat with a friend.
Future<void> openFriendChat(
  BuildContext context,
  String userId,
  String name,
) async {
  await tryApi(context, () async {
    final res = await api.post('/chat/direct/$userId');
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: res['conversationId'] as String,
          title: name,
        ),
      ),
    );
  });
}

/// Small profile of another student (from a group or a group chat), with "Add friend" or "Send a message".
Future<void> showStudentSheet(
  BuildContext context, {
  required String userId,
  required String name,
}) async {
  if (userId.isEmpty || userId == 'deleted' || userId == session.user?.id) {
    return;
  }
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.white,
    builder: (_) =>
        _StudentSheet(userId: userId, name: name, parentContext: context),
  );
}

/// What I am to this student: friends, request sent, request received, or nothing yet.
class _Relation {
  _Relation(this.user, Map<String, dynamic> friends, String userId)
    : isFriend = (friends['friends'] as List).any((u) => u['id'] == userId),
      sent = (friends['sent'] as List).any((r) => r['user']['id'] == userId),
      receivedId = (friends['received'] as List)
          .where((r) => r['user']['id'] == userId)
          .map((r) => r['id'] as String)
          .firstOrNull;
  final AppUser user;
  final bool isFriend;
  final bool sent;
  final String? receivedId;
}

class _StudentSheet extends StatefulWidget {
  const _StudentSheet({
    required this.userId,
    required this.name,
    required this.parentContext,
  });
  final String userId;
  final String name;
  final BuildContext parentContext;
  @override
  State<_StudentSheet> createState() => _StudentSheetState();
}

class _StudentSheetState extends State<_StudentSheet> {
  late Future<_Relation> _future = _load();
  bool _busy = false;

  Future<_Relation> _load() async {
    final user = AppUser.fromJson(
      (await api.get('/users/${widget.userId}'))['user'],
    );
    return _Relation(user, await api.get('/friends'), widget.userId);
  }

  Future<void> _act(Future<void> Function() call, String done) async {
    setState(() => _busy = true);
    final ok = await tryApi(context, call);
    if (!mounted) return;
    if (ok) showMessage(context, done);
    setState(() {
      _busy = false;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: FutureBuilder<_Relation>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return EmptyState(
                icon: Icons.cloud_off,
                title: 'Could not load',
                message: snap.error.toString(),
              );
            }
            final r = snap.data;
            final u = r?.user;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    InitialsAvatar(
                      u?.fullName ?? widget.name,
                      size: 64,
                      circle: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u?.fullName ?? widget.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (u != null && u.subtitle.isNotEmpty)
                            Text(
                              u.subtitle,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          if (u?.city != null && u!.city!.isNotEmpty)
                            Text(
                              u.city!,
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
                if (u != null && u.bio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(u.bio),
                  ),
                const SizedBox(height: 20),
                if (r == null)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (r.isFriend)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      openFriendChat(
                        widget.parentContext,
                        widget.userId,
                        r.user.fullName,
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Send a message'),
                  )
                else if (r.receivedId != null)
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _act(
                            () => api.post(
                              '/friends/requests/${r.receivedId}/accept',
                            ),
                            'You are now friends',
                          ),
                    icon: const Icon(Icons.check),
                    label: const Text('Accept friend request'),
                  )
                else if (r.sent)
                  const FilledButton(
                    onPressed: null,
                    child: Text('Friend request sent'),
                  )
                else
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _act(
                            () => api.post('/friends/requests', {
                              'userId': widget.userId,
                            }),
                            'Friend request sent',
                          ),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Add friend'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
