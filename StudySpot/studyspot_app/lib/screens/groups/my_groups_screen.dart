import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'group_details_screen.dart';
import 'join_requests_screen.dart';

class _MyGroupsData {
  _MyGroupsData(Map<String, dynamic> j)
    : joined = (j['joined'] as List)
          .map((g) => StudyGroup.fromJson(g))
          .toList(),
      requests = (j['requests'] as List)
          .map((r) => MyRequest.fromJson(r))
          .toList(),
      managed = (j['managed'] as List)
          .map((g) => StudyGroup.fromJson(g))
          .toList();
  final List<StudyGroup> joined, managed;
  final List<MyRequest> requests;
}

/// Design screen 5: "My groups" with Joined / Requests sent / Managed.
class MyGroupsScreen extends StatefulWidget {
  const MyGroupsScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<MyGroupsScreen> createState() => _MyGroupsScreenState();
}

class _MyGroupsScreenState extends State<MyGroupsScreen> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('My groups'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    for (final (i, label) in const [
                      (0, 'Joined'),
                      (1, 'Requests sent'),
                      (2, 'Managed'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _tab = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            decoration: BoxDecoration(
                              color: _tab == i
                                  ? AppColors.ink
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _tab == i
                                    ? Colors.white
                                    : AppColors.muted,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Loader<_MyGroupsData>(
                load: () async => _MyGroupsData(await api.get('/groups/mine')),
                builder: (context, data, reload) {
                  Future<void> open(String id) async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GroupDetailsScreen(groupId: id),
                      ),
                    );
                    reload();
                  }

                  final List<Widget> children;
                  if (_tab == 0) {
                    children = [
                      const _Section('Groups I joined'),
                      if (data.joined.isEmpty)
                        const EmptyState(
                          icon: Icons.groups_outlined,
                          title: 'You have not joined a group yet',
                        ),
                      for (final g in data.joined)
                        _StatusCard(
                          group: g,
                          pill: g.isAdmin
                              ? const Pill(
                                  'Admin',
                                  background: AppColors.blueLight,
                                  bold: true,
                                )
                              : Pill.status('ACCEPTED'),
                          subtitle: g.nextSession == null
                              ? '${g.memberCount} of ${g.maxMembers} members'
                              : 'Next: ${relativeDay(g.nextSession!)}',
                          onTap: () => open(g.id),
                        ),
                    ];
                  } else if (_tab == 1) {
                    children = [
                      const _Section('Pending and answered'),
                      if (data.requests.isEmpty)
                        const EmptyState(
                          icon: Icons.send_outlined,
                          title: 'No request sent yet',
                        ),
                      for (final r in data.requests)
                        _StatusCard(
                          group: r.group,
                          pill: Pill.status(r.status),
                          subtitle: switch (r.status) {
                            'PENDING' =>
                              r.sentAt == null
                                  ? 'Request sent'
                                  : 'Request sent ${_ago(r.sentAt!)}',
                            'ACCEPTED' =>
                              r.group.nextSession == null
                                  ? 'You are a member'
                                  : 'Next: ${relativeDay(r.group.nextSession!)}',
                            _ =>
                              r.reason.isNotEmpty
                                  ? r.reason
                                  : 'The admin declined your request',
                          },
                          onTap: () => open(r.group.id),
                        ),
                    ];
                  } else {
                    children = [
                      const _Section('Groups I manage'),
                      if (data.managed.isEmpty)
                        const EmptyState(
                          icon: Icons.admin_panel_settings_outlined,
                          title: 'You do not manage a group yet',
                        ),
                      for (final g in data.managed)
                        _StatusCard(
                          group: g,
                          pill: g.pendingRequests > 0
                              ? Pill(
                                  '${g.pendingRequests} request${g.pendingRequests > 1 ? 's' : ''}',
                                  background: AppColors.sun,
                                  bold: true,
                                )
                              : null,
                          subtitle:
                              '${g.memberCount} of ${g.maxMembers} members',
                          onTap: () async {
                            if (g.pendingRequests > 0) {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      JoinRequestsScreen(groupId: g.id),
                                ),
                              );
                              reload();
                            } else {
                              open(g.id);
                            }
                          },
                        ),
                    ];
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: children,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _ago(DateTime d) {
    final days = DateTime.now().difference(d).inDays;
    return days == 0
        ? 'today'
        : days == 1
        ? 'yesterday'
        : '$days days ago';
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.group,
    required this.subtitle,
    this.pill,
    this.onTap,
  });
  final StudyGroup group;
  final String subtitle;
  final Widget? pill;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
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
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (pill != null) ...[const SizedBox(width: 8), pill!],
          ],
        ),
      ),
    );
  }
}
