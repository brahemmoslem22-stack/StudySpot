import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import '../friends/student_sheet.dart';
import '../materials/materials_screen.dart';
import '../spots/spot_details_screen.dart';
import 'join_requests_screen.dart';
import 'success_screen.dart';

/// Design screen 3: "Group details".
class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({super.key, required this.groupId});
  final String groupId;
  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  bool _busy = false;

  Future<StudyGroup> _load() async => StudyGroup.fromJson(
    (await api.get('/groups/${widget.groupId}'))['group'],
  );

  Future<void> _sendRequest(
    StudyGroup g,
    Future<void> Function() reload,
  ) async {
    setState(() => _busy = true);
    final ok = await tryApi(
      context,
      () => api.post('/groups/${g.id}/requests'),
    );
    setState(() => _busy = false);
    if (!ok || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SuccessScreen.requestSent(g.name)),
    );
    reload();
  }

  Future<void> _leaveOrDelete(StudyGroup g) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(g.isAdmin ? 'Delete this group?' : 'Leave this group?'),
        content: Text(
          g.isAdmin
              ? 'The group and its chat will be deleted for everyone.'
              : 'You can send a new request later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(g.isAdmin ? 'Delete' : 'Leave'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await tryApi(
      context,
      () => g.isAdmin
          ? api.delete('/groups/${g.id}')
          : api.post('/groups/${g.id}/leave'),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Loader<StudyGroup>(
        load: _load,
        builder: (context, g, reload) {
          final ages = g.ageMin == null
              ? null
              : (g.ageMin == g.ageMax
                    ? 'age ${g.ageMin}'
                    : 'ages ${g.ageMin}–${g.ageMax}');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.blue,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(32),
                        ),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        24,
                        MediaQuery.of(context).padding.top + 8,
                        24,
                        26,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const BackSquare(onDark: true),
                              const Expanded(
                                child: Text(
                                  'Group details',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 52,
                                child: g.isMember
                                    ? IconButton(
                                        onPressed: () => _leaveOrDelete(g),
                                        icon: Icon(
                                          g.isAdmin
                                              ? Icons.delete_outline
                                              : Icons.logout,
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            g.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _HeaderPill(g.specialty),
                              _HeaderPill(g.level),
                              if (g.match != null)
                                _HeaderPill('${g.match}% match'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (g.description.isNotEmpty)
                            Text(
                              g.description,
                              style: const TextStyle(fontSize: 16, height: 1.5),
                            ),
                          const SizedBox(height: 8),
                          InfoRow(
                            icon: Icons.calendar_today_outlined,
                            title: scheduleText(g.days, g.startTime, g.endTime),
                            subtitle: g.nextSession == null
                                ? null
                                : 'Next session ${relativeDay(g.nextSession!)}',
                          ),
                          InfoRow(
                            icon: g.isOnline
                                ? Icons.videocam_outlined
                                : Icons.place_outlined,
                            title: g.isOnline ? 'Online' : g.meetingPlace,
                            subtitle: g.isOnline
                                ? (g.isMember
                                      ? 'Tap to open the meeting link'
                                      : 'The link is shown to members')
                                : [
                                    if (g.distanceKm != null)
                                      '${g.distanceKm} km away',
                                    if (g.meetingLink.isEmpty && !g.isOnline)
                                      'Meeting place',
                                  ].join(' · '),
                            onTap: g.isOnline && g.meetingLink.isNotEmpty
                                ? () => launchUrl(
                                    Uri.parse(g.meetingLink),
                                    mode: LaunchMode.externalApplication,
                                  )
                                : null,
                          ),
                          InfoRow(
                            icon: Icons.people_outline,
                            title:
                                '${g.memberCount} of ${g.maxMembers} members',
                            subtitle: ages,
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Members',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Text(
                            'Tap a member to see their profile and add them as a friend',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final m in g.members)
                            _MemberRow(member: m, isAdmin: m.id == g.creatorId),
                          const SizedBox(height: 20),
                          AppCard(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MaterialsScreen(
                                  standalone: true,
                                  specialtyHint: g.specialty,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: AppColors.teal,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.menu_book_outlined,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Revision materials',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'National-exam documents',
                                        style: TextStyle(
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                          if (g.isMember && g.whatsappLink.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => launchUrl(
                                Uri.parse(g.whatsappLink),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(Icons.chat_outlined),
                              label: const Text('Open the WhatsApp group'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                padding: EdgeInsets.fromLTRB(
                  24,
                  14,
                  24,
                  14 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (g.isAdmin) ...[
                      OutlinedButton(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => JoinRequestsScreen(groupId: g.id),
                            ),
                          );
                          reload();
                        },
                        child: const Text('Join requests'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (g.isAdmin) ...[
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.errorText,
                        ),
                        onPressed: () => _leaveOrDelete(g),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete group'),
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (g.isMember)
                      FilledButton(
                        onPressed: g.conversationId == null
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    conversationId: g.conversationId!,
                                    title: g.name,
                                  ),
                                ),
                              ),
                        child: const Text('Open group chat'),
                      )
                    else if (g.myRequestStatus == 'PENDING')
                      const FilledButton(
                        onPressed: null,
                        child: Text('Request pending'),
                      )
                    else if (g.isFull)
                      const FilledButton(
                        onPressed: null,
                        child: Text('Group is full'),
                      )
                    else
                      FilledButton(
                        onPressed: _busy ? null : () => _sendRequest(g, reload),
                        child: const Text('Send join request'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    ),
  );
}

/// One member: avatar, name, "Admin" for the creator. Tap to see the profile (and add as a friend).
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.isAdmin});
  final GroupMember member;
  final bool isAdmin;
  @override
  Widget build(BuildContext context) {
    final me = member.id == session.user?.id;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: me
          ? null
          : () => showStudentSheet(
              context,
              userId: member.id,
              name: member.fullName,
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            InitialsAvatar(member.fullName, size: 44, circle: true),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                me ? '${member.fullName} (you)' : member.fullName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isAdmin)
              const Pill('Admin', background: AppColors.sun, bold: true),
            if (!me) const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
