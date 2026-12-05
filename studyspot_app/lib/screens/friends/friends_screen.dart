import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/conversations_screen.dart';
import 'student_sheet.dart';

class _FriendsData {
  _FriendsData(Map<String, dynamic> j)
    : friends = (j['friends'] as List).map((u) => AppUser.fromJson(u)).toList(),
      received = (j['received'] as List)
          .map(
            (r) => (id: r['id'] as String, user: AppUser.fromJson(r['user'])),
          )
          .toList(),
      sent = (j['sent'] as List)
          .map((r) => AppUser.fromJson(r['user']))
          .toList();
  final List<AppUser> friends;
  final List<({String id, AppUser user})> received;
  final List<AppUser> sent;
}

/// Friends tab: my friends (tap one to chat), requests, and search to add classmates.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key, this.asTab = false});
  final bool asTab; // shown in the bottom bar: no back button
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _loader = GlobalKey<LoaderState<_FriendsData>>();
  final _search = TextEditingController();
  List<AppUser>? _results;

  Future<void> _doSearch() async {
    final q = _search.text.trim();
    if (q.length < 2) return setState(() => _results = null);
    final res = await api.get('/users/search', query: {'q': q});
    setState(
      () => _results = (res['users'] as List)
          .map((u) => AppUser.fromJson(u))
          .toList(),
    );
  }

  Future<void> _openChat(AppUser friend) =>
      openFriendChat(context, friend.id, friend.fullName);

  Widget _person(AppUser u, {Widget? trailing, VoidCallback? onTap}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          InitialsAvatar(u.fullName, size: 50, circle: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.fullName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                if (u.subtitle.isNotEmpty)
                  Text(
                    u.subtitle,
                    style: const TextStyle(color: AppColors.muted),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TitleBar(
              'Friends',
              showBack: !widget.asTab,
              action: IconButton(
                tooltip: 'All my chats',
                icon: const Icon(Icons.forum_outlined, color: AppColors.blue),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ConversationsScreen(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                controller: _search,
                onSubmitted: (_) => _doSearch(),
                onChanged: (v) =>
                    v.isEmpty ? setState(() => _results = null) : null,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Find students by name',
                  prefixIcon: Icon(Icons.person_search_outlined),
                ),
              ),
            ),
            Expanded(
              child: Loader<_FriendsData>(
                key: _loader,
                load: () async => _FriendsData(await api.get('/friends')),
                builder: (context, data, reload) {
                  final friendIds = data.friends.map((f) => f.id).toSet();
                  final sentIds = data.sent.map((f) => f.id).toSet();
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      if (_results != null) ...[
                        const Text(
                          'Search results',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_results!.isEmpty)
                          const Text(
                            'Nobody found.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        for (final u in _results!)
                          _person(
                            u,
                            trailing: friendIds.contains(u.id)
                                ? const Pill(
                                    'Friend',
                                    background: AppColors.teal,
                                    bold: true,
                                  )
                                : sentIds.contains(u.id)
                                ? Pill.status('PENDING')
                                : IconButton(
                                    icon: const Icon(
                                      Icons.person_add_alt_1,
                                      color: AppColors.blue,
                                    ),
                                    onPressed: () async {
                                      if (await tryApi(
                                        context,
                                        () => api.post('/friends/requests', {
                                          'userId': u.id,
                                        }),
                                      )) {
                                        reload();
                                      }
                                    },
                                  ),
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (data.received.isNotEmpty) ...[
                        const Text(
                          'Requests for you',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final r in data.received)
                          _person(
                            r.user,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: AppColors.coral,
                                  ),
                                  onPressed: () async {
                                    await tryApi(
                                      context,
                                      () => api.post(
                                        '/friends/requests/${r.id}/decline',
                                      ),
                                    );
                                    reload();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.check,
                                    color: AppColors.teal,
                                  ),
                                  onPressed: () async {
                                    await tryApi(
                                      context,
                                      () => api.post(
                                        '/friends/requests/${r.id}/accept',
                                      ),
                                    );
                                    reload();
                                  },
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),
                      ],
                      const Text(
                        'My friends',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (data.friends.isEmpty)
                        const Text(
                          'Search for classmates above to add them.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      for (final f in data.friends)
                        _person(
                          f,
                          trailing: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            onPressed: () => _openChat(f),
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              size: 18,
                            ),
                            label: const Text('Chat'),
                          ),
                          onTap: () => _openChat(f),
                        ),
                      if (data.sent.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Waiting for an answer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final u in data.sent)
                          _person(u, trailing: Pill.status('PENDING')),
                      ],
                    ],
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
