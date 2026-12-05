import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../location.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'create_group_screen.dart';
import 'filter_sheet.dart';
import 'group_card.dart';
import 'group_details_screen.dart';
import 'my_groups_screen.dart';

/// Design screen 1: "Find a group".
class FindGroupScreen extends StatefulWidget {
  const FindGroupScreen({super.key});
  @override
  State<FindGroupScreen> createState() => _FindGroupScreenState();
}

class _FindGroupScreenState extends State<FindGroupScreen> {
  final _search = TextEditingController();
  String _tab = 'FOR_YOU';
  GroupFilters _filters = GroupFilters();
  double? _lat, _lng;
  Future<List<StudyGroup>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(
      () => _future = fetchGroups(
        _filters,
        q: _search.text,
        tab: _tab,
        lat: _lat,
        lng: _lng,
      ),
    );
  }

  Future<void> _setTab(String tab) async {
    if (tab == 'NEARBY' && _lat == null) {
      final pos = await currentPosition();
      if (pos == null) {
        if (mounted) {
          showMessage(
            context,
            'Turn on location to see groups near you',
            error: true,
          );
        }
        return;
      }
      _lat = pos.latitude;
      _lng = pos.longitude;
    }
    _tab = tab;
    _reload();
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<GroupFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) =>
          FilterSheet(initial: _filters, q: _search.text, tab: _tab),
    );
    if (result != null) {
      _filters = result;
      _reload();
    }
  }

  Future<void> _open(StudyGroup g) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GroupDetailsScreen(groupId: g.id)),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final user = session.user!;
    final profile = [
      user.specialty,
      user.level,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.sun,
        foregroundColor: AppColors.ink,
        elevation: 2,
        shape: const StadiumBorder(),
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
          );
          if (created == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Create group',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Find a group',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (profile.isNotEmpty)
                          Text(
                            'Matched to $profile',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 16,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Material(
                    color: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyGroupsScreen(),
                          ),
                        );
                        _reload();
                      },
                      child: const SizedBox(
                        width: 54,
                        height: 54,
                        child: Icon(Icons.people_outline, color: AppColors.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _reload(),
                      decoration: InputDecoration(
                        hintText: 'Search by subject, school or name',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Material(
                    color: AppColors.blue,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _openFilters,
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: Badge(
                          isLabelVisible: _filters.count > 0,
                          label: Text('${_filters.count}'),
                          child: const Icon(
                            Icons.filter_list,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 70,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
                children: [
                  for (final t in const [
                    ('FOR_YOU', 'For you'),
                    ('NEARBY', 'Nearby'),
                    ('ONLINE', 'Online'),
                    ('SOON', 'Starting soon'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoicePill(
                        label: t.$2,
                        selected: _tab == t.$1,
                        onTap: () => _setTab(t.$1),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<StudyGroup>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return EmptyState(
                      icon: Icons.cloud_off,
                      title: 'Could not load groups',
                      message: snap.error.toString(),
                      action: OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Try again'),
                      ),
                    );
                  }
                  final groups = snap.data!;
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 100),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                switch (_tab) {
                                  'NEARBY' => 'Near you',
                                  'ONLINE' => 'Online groups',
                                  'SOON' => 'Meeting in the next 48 hours',
                                  _ => 'Suggested for your profile',
                                },
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${groups.length} groups',
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (groups.isEmpty)
                          const EmptyState(
                            icon: Icons.groups_outlined,
                            title: 'No group yet',
                            message:
                                'Change the filters or create the first group.',
                          ),
                        for (final g in groups)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: GroupCard(group: g, onTap: () => _open(g)),
                          ),
                      ],
                    ),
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

/// Shared by the screen and the filter sheet (to show "Show N groups").
Future<List<StudyGroup>> fetchGroups(
  GroupFilters f, {
  String q = '',
  String tab = 'FOR_YOU',
  double? lat,
  double? lng,
}) async {
  final res = await api.get(
    '/groups',
    query: {
      'q': q.trim(),
      'tab': tab,
      'specialty': f.specialties.join(','),
      'level': f.levels.join(','),
      'style': f.styles.length == 1 ? f.styles.first : null,
      'age': f.age,
      'lat': lat,
      'lng': lng,
    },
  );
  return (res['groups'] as List).map((g) => StudyGroup.fromJson(g)).toList();
}
