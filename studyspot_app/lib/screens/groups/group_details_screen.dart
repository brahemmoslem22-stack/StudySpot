import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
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

  Future<StudyGroup> _load() async => StudyGroup.fromJson((await api.get('/groups/${widget.groupId}'))['group']);

  Future<void> _sendRequest(StudyGroup g, Future<void> Function() reload) async {
    setState(() => _busy = true);
    final ok = await tryApi(context, () => api.post('/groups/${g.id}/requests'));
    setState(() => _busy = false);
    if (!ok || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SuccessScreen.requestSent(g.name)));
    reload();
  }

  Future<void> _leaveOrDelete(StudyGroup g) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(g.isAdmin ? 'Delete this group?' : 'Leave this group?'),
        content: Text(g.isAdmin ? 'The group and its chat will be deleted for everyone.' : 'You can send a new request later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(g.isAdmin ? 'Delete' : 'Leave')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await tryApi(context, () => g.isAdmin ? api.delete('/groups/${g.id}') : api.post('/groups/${g.id}/leave'));
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Loader<StudyGroup>(
        load: _load,
        builder: (context, g, reload) {
          final ages = g.ageMin == null ? null : (g.ageMin == g.ageMax ? 'age ${g.ageMin}' : 'ages ${g.ageMin}–${g.ageMax}');
          return Column(children: [
            Expanded(
              child: ListView(padding: EdgeInsets.zero, children: [
                Container(
                  decoration: const BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
                  padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 8, 24, 26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const BackSquare(onDark: true),
                      const Expanded(child: Text('Group details', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16))),
                      SizedBox(
                        width: 52,
                        child: g.isMember
                            ? IconButton(onPressed: () => _leaveOrDelete(g), icon: Icon(g.isAdmin ? Icons.delete_outline : Icons.logout, color: Colors.white))
                            : null,
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Text(g.name, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.2)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _HeaderPill(g.specialty),
                      _HeaderPill(g.level),
                      if (g.match != null) _HeaderPill('${g.match}% match'),
                    ]),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (g.description.isNotEmpty) Text(g.description, style: const TextStyle(fontSize: 16, height: 1.5)),
                    const SizedBox(height: 8),
                    InfoRow(
                      icon: Icons.calendar_today_outlined,
                      title: scheduleText(g.days, g.startTime, g.endTime),
                      subtitle: g.nextSession == null ? null : 'Next session ${relativeDay(g.nextSession!)}',
                    ),
                    InfoRow(
                      icon: g.isOnline ? Icons.videocam_outlined : Icons.place_outlined,
                      title: g.isOnline ? 'Online' : g.meetingPlace,
                      subtitle: g.isOnline
                          ? (g.isMember ? 'Tap to open the meeting link' : 'The link is shown to members')
                          : [if (g.distanceKm != null) '${g.distanceKm} km away', if (g.meetingLink.isEmpty && !g.isOnline) 'Meeting place'].join(' · '),
                      onTap: g.isOnline && g.meetingLink.isNotEmpty ? () => launchUrl(Uri.parse(g.meetingLink), mode: LaunchMode.externalApplication) : null,
                    ),
                    InfoRow(icon: Icons.people_outline, title: '${g.memberCount} of ${g.maxMembers} members', subtitle: ages),
                    const SizedBox(height: 20),
                    const Text('Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _MemberStack(members: g.members),
                    const SizedBox(height: 20),
                    AppCard(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MaterialsScreen(standalone: true, specialtyHint: g.specialty))),
                      child: Row(children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(color: AppColors.teal, borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.menu_book_outlined, color: AppColors.ink),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Revision materials', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            Text('National-exam documents', style: TextStyle(color: AppColors.muted)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right),
                      ]),
                    ),
                    if (g.isMember && g.whatsappLink.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse(g.whatsappLink), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Open the WhatsApp group'),
                      ),
                    ],
                  ]),
                ),
              ]),
            ),
            Container(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
              padding: EdgeInsets.fromLTRB(24, 14, 24, 14 + MediaQuery.of(context).padding.bottom),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (g.isAdmin) ...[
                  OutlinedButton(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JoinRequestsScreen(groupId: g.id)));
                      reload();
                    },
                    child: const Text('Join requests'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (g.isMember)
                  FilledButton(
                    onPressed: g.conversationId == null
                        ? null
                        : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(conversationId: g.conversationId!, title: g.name))),
                    child: const Text('Open group chat'),
                  )
                else if (g.myRequestStatus == 'PENDING')
                  const FilledButton(onPressed: null, child: Text('Request pending'))
                else if (g.isFull)
                  const FilledButton(onPressed: null, child: Text('Group is full'))
                else
                  FilledButton(onPressed: _busy ? null : () => _sendRequest(g, reload), child: const Text('Send join request')),
              ]),
            ),
          ]);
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
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

/// Overlapping circles with initials, "+N" at the end.
class _MemberStack extends StatelessWidget {
  const _MemberStack({required this.members});
  final List<GroupMember> members;
  @override
  Widget build(BuildContext context) {
    const shown = 4;
    final visible = members.take(shown).toList();
    final extra = members.length - visible.length;
    final count = visible.length + (extra > 0 ? 1 : 0);
    return SizedBox(
      height: 48,
      width: count * 38.0 + 10,
      child: Stack(children: [
        for (var i = 0; i < visible.length; i++)
          Positioned(left: i * 38.0, child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), padding: const EdgeInsets.all(2), child: InitialsAvatar(visible[i].fullName, size: 44, circle: true))),
        if (extra > 0)
          Positioned(
            left: visible.length * 38.0,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: AppColors.border)),
              child: Text('+$extra', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
    );
  }
}
