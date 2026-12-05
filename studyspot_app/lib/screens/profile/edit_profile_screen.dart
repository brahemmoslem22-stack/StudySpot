import 'package:material_ui/material_ui.dart';

import '../../age.dart';
import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final u = session.user!;
  late final _name = TextEditingController(text: u.fullName);
  late final _city = TextEditingController(text: u.city);
  late final _bio = TextEditingController(text: u.bio);
  late final _phone = TextEditingController(text: u.phone);
  late String? _specialty = u.specialty;
  late String? _level = u.level;
  late DateTime? _birthDate = u.birthDate;
  Catalog? _catalog;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    session.catalog().then((c) => setState(() => _catalog = c));
  }

  Future<void> _save() async {
    if (_birthDate != null && ageOn(_birthDate!) < minAge) {
      return setState(() => _error = ageError);
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await session.updateProfile({
        'fullName': _name.text.trim(),
        'bio': _bio.text.trim(),
        if (_birthDate != null) 'birthDate': birthDateParam(_birthDate!),
        if (u.isOwner) 'phone': _phone.text.trim(),
        if (!u.isOwner) ...{
          'city': _city.text.trim(),
          'specialty': _specialty,
          'level': _level,
        },
      });
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _catalog;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const TitleBar('Edit profile'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('Full name'),
                  TextField(controller: _name),
                  const FieldLabel('Birth date'),
                  OutlinedButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _birthDate ?? DateTime(now.year - 19),
                        firstDate: DateTime(now.year - 80),
                        lastDate: now,
                      );
                      if (d != null) {
                        setState(() {
                          _birthDate = d;
                          _error = ageOn(d) < minAge ? ageError : null;
                        });
                      }
                    },
                    child: Text(
                      _birthDate == null
                          ? 'Choose a date'
                          : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                    ),
                  ),
                  if (!u.isOwner && c != null) ...[
                    const FieldLabel('Specialty and level'),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue:
                                c.groupSpecialties.contains(_specialty)
                                ? _specialty
                                : null,
                            isExpanded: true,
                            hint: const Text('Specialty'),
                            items: [
                              for (final s in c.groupSpecialties)
                                DropdownMenuItem(value: s, child: Text(s)),
                            ],
                            onChanged: (v) => setState(() => _specialty = v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: c.groupLevels.contains(_level)
                                ? _level
                                : null,
                            isExpanded: true,
                            hint: const Text('Level'),
                            items: [
                              for (final l in c.groupLevels)
                                DropdownMenuItem(value: l, child: Text(l)),
                            ],
                            onChanged: (v) => setState(() => _level = v),
                          ),
                        ),
                      ],
                    ),
                    const FieldLabel('City'),
                    TextField(controller: _city),
                  ],
                  if (u.isOwner) ...[
                    const FieldLabel('Phone'),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                  const FieldLabel('About me'),
                  TextField(controller: _bio, maxLines: 4),
                  FieldError(_error),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving…' : 'Save'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
