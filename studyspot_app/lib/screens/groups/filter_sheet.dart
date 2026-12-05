import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'find_group_screen.dart';

class GroupFilters {
  GroupFilters({
    Set<String>? specialties,
    Set<String>? levels,
    Set<String>? styles,
    this.age,
  }) : specialties = specialties ?? {},
       levels = levels ?? {},
       styles = styles ?? {};
  final Set<String> specialties;
  final Set<String> levels;
  final Set<String> styles; // IN_PERSON, ONLINE
  String? age; // 18-20, 20-22, 22+

  int get count =>
      specialties.length +
      levels.length +
      (styles.length == 1 ? 1 : 0) +
      (age == null ? 0 : 1);
  GroupFilters copy() => GroupFilters(
    specialties: {...specialties},
    levels: {...levels},
    styles: {...styles},
    age: age,
  );
}

/// Design screen 2: the "Filter groups" bottom sheet.
class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    required this.initial,
    required this.q,
    required this.tab,
  });
  final GroupFilters initial;
  final String q;
  final String tab;
  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late GroupFilters _f = widget.initial.copy();
  Catalog? _catalog;
  int? _count;

  @override
  void initState() {
    super.initState();
    session.catalog().then((c) => setState(() => _catalog = c));
    _updateCount();
  }

  Future<void> _updateCount() async {
    try {
      final groups = await fetchGroups(_f, q: widget.q, tab: widget.tab);
      if (mounted) setState(() => _count = groups.length);
    } catch (_) {}
  }

  void _toggle(Set<String> set, String v) {
    setState(() => set.contains(v) ? set.remove(v) : set.add(v));
    _updateCount();
  }

  Widget _section(String title, List<Widget> chips) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      Wrap(spacing: 10, runSpacing: 10, children: chips),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = _catalog;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 54,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.sun.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Filter groups',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              if (c == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _section('Specialty', [
                  for (final s in c.groupSpecialties)
                    ChoicePill(
                      label: s,
                      selected: _f.specialties.contains(s),
                      onTap: () => _toggle(_f.specialties, s),
                    ),
                ]),
                _section('Level', [
                  for (final l in c.groupLevels)
                    ChoicePill(
                      label: l,
                      selected: _f.levels.contains(l),
                      onTap: () => _toggle(_f.levels, l),
                    ),
                ]),
                _section('Meeting style', [
                  ChoicePill(
                    label: 'In person',
                    selected: _f.styles.contains('IN_PERSON'),
                    onTap: () => _toggle(_f.styles, 'IN_PERSON'),
                  ),
                  ChoicePill(
                    label: 'Online',
                    selected: _f.styles.contains('ONLINE'),
                    onTap: () => _toggle(_f.styles, 'ONLINE'),
                  ),
                ]),
                _section('Age range', [
                  for (final a in const ['18-20', '20-22', '22+'])
                    ChoicePill(
                      label: a.replaceAll('-', '–'),
                      selected: _f.age == a,
                      onTap: () {
                        setState(() => _f.age = _f.age == a ? null : a);
                        _updateCount();
                      },
                    ),
                ]),
              ],
              const SizedBox(height: 28),
              Row(
                children: [
                  SizedBox(
                    width: 116,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() => _f = GroupFilters());
                        _updateCount();
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_f),
                      child: Text(
                        _count == null ? 'Show groups' : 'Show $_count groups',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
