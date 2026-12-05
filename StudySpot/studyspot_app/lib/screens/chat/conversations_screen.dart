import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

/// All my chats: study groups and friends.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('Messages'),
            Expanded(
              child: Loader<List<Conversation>>(
                load: () async =>
                    ((await api.get('/chat/conversations'))['conversations']
                            as List)
                        .map((c) => Conversation.fromJson(c))
                        .toList(),
                builder: (context, convs, reload) {
                  if (convs.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          icon: Icons.chat_bubble_outline,
                          title: 'No chat yet',
                          message: 'Join a study group or add a friend to start chatting.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: convs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final c = convs[i];
                      return AppCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                conversationId: c.id,
                                title: c.title,
                              ),
                            ),
                          );
                          reload();
                        },
                        child: Row(
                          children: [
                            InitialsAvatar(
                              c.title,
                              size: 52,
                              circle: c.type == 'DIRECT',
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    c.lastMessagePreview.isEmpty
                                        ? (c.type == 'GROUP'
                                              ? 'Group chat'
                                              : 'Say hello!')
                                        : c.lastMessagePreview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (c.type == 'GROUP')
                              const Icon(
                                Icons.groups_outlined,
                                color: AppColors.muted,
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
