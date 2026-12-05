import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'success_screen.dart';

/// Design screens 7 and 8: "Create a group" and its error state.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  final _place = TextEditingController();
  final _about = TextEditingController();
  final _whatsapp = TextEditingController();
  String? _specialty = session.user?.specialty;
  String? _level = session.user?.level;
  final Set<int> _days = {};
  TimeOfDay? _start;
  TimeOfDay? _end;
  int _max = 8;
  String? _spotId;
  Map<String, String> _errors = {};
  bool _saving = false;
  Catalog? _catalog;

  @override
  void initState() {
    super.initState();
    session.catalog().then(
      (c) => setState(() {
        _catalog = c;
        if (!c.groupSpecialties.contains(_specialty)) {
          _specialty = c.groupSpecialties.first;
        }
        if (!c.groupLevels.contains(_level)) _level = c.groupLevels.first;
      }),
    );
  }

  String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDays() async {
    final picked = {..._days};
    await showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Meeting days',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in [1, 2, 3, 4, 5, 6, 0])
                    ChoicePill(
                      label: weekDays[d],
                      selected: picked.contains(d),
                      onTap: () => setSheet(
                        () => picked.contains(d)
                            ? picked.remove(d)
                            : picked.add(d),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
    setState(() {
      _days
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _pickTime() async {
    final start = await showTimePicker(
      context: context,
      initialTime: _start ?? const TimeOfDay(hour: 18, minute: 0),
      helpText: 'Start time',
    );
    if (start == null || !mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime:
          _end ?? TimeOfDay(hour: (start.hour + 2) % 24, minute: start.minute),
      helpText: 'End time',
    );
    if (end == null) return;
    setState(() {
      _start = start;
      _end = end;
    });
  }

  Future<void> _pickSpot() async {
    final res = await api.get('/spots');
    final spots = (res['spots'] as List).map((s) => Spot.fromJson(s)).toList();
    if (!mounted) return;
    final chosen = await showModalBottomSheet<Spot>(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (c) => ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Choose a spot',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          for (final s in spots)
            ListTile(
              title: Text(s.name),
              subtitle: Text(s.place),
              onTap: () => Navigator.pop(c, s),
            ),
        ],
      ),
    );
    if (chosen != null) {
      setState(() {
        _spotId = chosen.id;
        _place.text = [
          chosen.name,
          chosen.city,
        ].where((x) => x.isNotEmpty).join(', ');
      });
    }
  }

  Future<void> _submit() async {
    // Check the name here too so the error shows instantly (design screen 8)
    if (_name.text.trim().isEmpty) {
      setState(
        () => _errors = {'name': 'Add a group name so others can find it.'},
      );
      return;
    }
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      final res = await api.post('/groups', {
        'name': _name.text.trim(),
        'specialty': _specialty,
        'level': _level,
        'meetingPlace': _place.text.trim(),
        'spotId': _spotId,
        'days': _days.toList(),
        'startTime': _start == null ? null : _hhmm(_start!),
        'endTime': _end == null ? null : _hhmm(_end!),
        'maxMembers': _max,
        'description': _about.text.trim(),
        'whatsappLink': _whatsapp.text.trim(),
      });
      final g = StudyGroup.fromJson(res['group']);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuccessScreen.groupCreated(g.id, g.name),
        ),
      );
    } on ApiException catch (e) {
      setState(
        () => _errors = e.fields.isNotEmpty ? e.fields : {'form': e.message},
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _deco(String hint, String? error) => InputDecoration(
    hintText: hint,
    fillColor: error != null ? AppColors.errorFill : AppColors.white,
    enabledBorder: error != null
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.coral),
          )
        : null,
  );

  Widget _pickerBox(
    String text,
    bool empty,
    VoidCallback onTap, {
    String? error,
  }) {
    return Material(
      color: error != null ? AppColors.errorFill : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: error != null ? AppColors.coral : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 58,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 16,
              color: empty ? AppColors.muted : AppColors.ink,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    items: [
      for (final i in items)
        DropdownMenuItem(
          value: i,
          child: Text(i, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
    isExpanded: true,
    borderRadius: BorderRadius.circular(16),
  );

  @override
  Widget build(BuildContext context) {
    final c = _catalog;
    final daysText = _days.isEmpty
        ? 'Days'
        : ([
            1,
            2,
            3,
            4,
            5,
            6,
            0,
          ].where(_days.contains).map((d) => weekDays[d]).join(', '));
    final timeLabel = _start == null
        ? 'Time'
        : '${timeText(_hhmm(_start!))} – ${timeText(_hhmm(_end!))}';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('Create a group'),
            Expanded(
              child: c == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      children: [
                        const FieldLabel('Group name'),
                        TextField(
                          controller: _name,
                          decoration: _deco(
                            'e.g. Analysis revision crew',
                            _errors['name'],
                          ),
                          onChanged: (_) {
                            if (_errors.containsKey('name')) {
                              setState(() => _errors.remove('name'));
                            }
                          },
                        ),
                        FieldError(_errors['name']),
                        const FieldLabel('Specialty and level'),
                        Row(
                          children: [
                            Expanded(
                              child: _dropdown(
                                _specialty,
                                c.groupSpecialties,
                                (v) => setState(() => _specialty = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _dropdown(
                                _level,
                                c.groupLevels,
                                (v) => setState(() => _level = v),
                              ),
                            ),
                          ],
                        ),
                        const FieldLabel('Meeting place'),
                        TextField(
                          controller: _place,
                          decoration:
                              _deco(
                                'Library, café, or online link',
                                _errors['meetingPlace'],
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: 'Choose a spot from the app',
                                  icon: const Icon(Icons.place_outlined),
                                  onPressed: _pickSpot,
                                ),
                              ),
                          onChanged: (_) => _spotId = null,
                        ),
                        FieldError(_errors['meetingPlace']),
                        const FieldLabel('Schedule'),
                        Row(
                          children: [
                            Expanded(
                              child: _pickerBox(
                                daysText,
                                _days.isEmpty,
                                _pickDays,
                                error: _errors['days'],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _pickerBox(
                                timeLabel,
                                _start == null,
                                _pickTime,
                                error: _errors['time'],
                              ),
                            ),
                          ],
                        ),
                        FieldError(_errors['days'] ?? _errors['time']),
                        const FieldLabel('Maximum members'),
                        Row(
                          children: [
                            for (final n in c.groupSizes)
                              Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: ChoicePill(
                                  label: '$n',
                                  round: true,
                                  selected: _max == n,
                                  onTap: () => setState(() => _max = n),
                                ),
                              ),
                          ],
                        ),
                        const FieldLabel('About the group'),
                        TextField(
                          controller: _about,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'What will you study together?',
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Optional. Visible to students who view your group.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const FieldLabel('WhatsApp group link'),
                        TextField(
                          controller: _whatsapp,
                          keyboardType: TextInputType.url,
                          decoration: _deco(
                            'https://chat.whatsapp.com/...',
                            _errors['whatsappLink'],
                          ),
                        ),
                        FieldError(_errors['whatsappLink']),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Optional. Only members see it. The app also has its own group chat.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        FieldError(
                          _errors['form'] ??
                              _errors['maxMembers'] ??
                              _errors['specialty'] ??
                              _errors['level'],
                        ),
                      ],
                    ),
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Creating…' : 'Create group'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
