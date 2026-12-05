import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class _RequestsData {
  _RequestsData(Map<String, dynamic> j)
    : groupName = j['groupName'] as String,
      requests = (j['requests'] as List)
          .map((r) => PendingRequest.fromJson(r))
          .toList();
  final String groupName;
  final List<PendingRequest> requests;
}

/// Design screen 6: "Join requests" (group admin).
class JoinRequestsScreen extends StatelessWidget {
  const JoinRequestsScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TitleBar('Join requests'),
            Expanded(
              child: Loader<_RequestsData>(
                load: () async =>
                    _RequestsData(await api.get('/groups/$groupId/requests')),
                builder: (context, data, reload) {
                  Future<void> answer(PendingRequest r, String action) async {
                    final ok = await tryApi(
                      context,
                      () =>
                          api.post('/groups/$groupId/requests/${r.id}/$action'),
                    );
                    if (ok && context.mounted) {
                      showMessage(
                        context,
                        action == 'accept'
                            ? '${r.student.fullName} joined the group'
                            : 'Request declined',
                      );
                    }
                    reload();
                  }

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      Text(
                        '${data.groupName} · ${data.requests.length} waiting',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (data.requests.isEmpty)
                        const EmptyState(
                          icon: Icons.inbox_outlined,
                          title: 'No request waiting',
                        ),
                      for (final r in data.requests)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: AppCard(
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    InitialsAvatar(
                                      r.student.fullName,
                                      size: 64,
                                      circle: true,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.student.fullName,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            r.student.subtitle,
                                            style: const TextStyle(
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _AnswerButton(
                                        label: 'Decline',
                                        icon: Icons.close,
                                        color: AppColors.coral,
                                        onTap: () => answer(r, 'decline'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _AnswerButton(
                                        label: 'Accept',
                                        icon: Icons.check,
                                        color: AppColors.teal,
                                        onTap: () => answer(r, 'accept'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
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

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.ink, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
