import 'package:material_ui/material_ui.dart';

import '../../age.dart';
import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String _role = 'STUDENT';
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birthDate;
  String? _specialty;
  String? _level;
  bool _loading = false;
  String? _error;
  Catalog? _catalog;

  @override
  void initState() {
    super.initState();
    session
        .catalog()
        .then((c) => setState(() => _catalog = c))
        .catchError((_) {});
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 19),
      firstDate: DateTime(now.year - 80),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _error = ageOn(picked) < minAge ? ageError : null;
      });
    }
  }

  Future<void> _submit() async {
    if (_password.text.length < 8) {
      return setState(
        () => _error = 'Password must have at least 8 characters',
      );
    }
    if (_birthDate == null) {
      return setState(() => _error = 'Enter your birth date');
    }
    if (ageOn(_birthDate!) < minAge) return setState(() => _error = ageError);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await session.register({
        'fullName': _name.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        'role': _role,
        'birthDate': birthDateParam(_birthDate!),
        if (_role == 'STUDENT') ...{
          'specialty': _specialty,
          'level': _level,
          'city': _city.text.trim(),
        },
        if (_role == 'OWNER') 'phone': _phone.text.trim(),
      });
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dropdown(
    String hint,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      hint: Text(hint),
      items: [
        for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
      ],
      onChanged: onChanged,
      borderRadius: BorderRadius.circular(16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = _role == 'STUDENT';
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const TitleBar('Create an account'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FieldLabel('I am'),
                  Row(
                    children: [
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.school,
                          title: 'A student',
                          selected: student,
                          onTap: () => setState(() => _role = 'STUDENT'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.storefront,
                          title: 'A spot owner',
                          selected: !student,
                          onTap: () => setState(() => _role = 'OWNER'),
                        ),
                      ),
                    ],
                  ),
                  const FieldLabel('Full name'),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Yasmine Ben Ali',
                    ),
                  ),
                  const FieldLabel('Email'),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'you@email.com',
                    ),
                  ),
                  const FieldLabel('Password'),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'At least 8 characters',
                    ),
                  ),
                  const FieldLabel('Birth date (you must be 18 or older)'),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      alignment: Alignment.centerLeft,
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onPressed: _pickBirthDate,
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(
                      _birthDate == null
                          ? 'Choose a date'
                          : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                    ),
                  ),
                  if (student) ...[
                    const FieldLabel('Specialty and level'),
                    Row(
                      children: [
                        Expanded(
                          child: _dropdown(
                            'Specialty',
                            _specialty,
                            _catalog?.groupSpecialties ?? [],
                            (v) => setState(() => _specialty = v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _dropdown(
                            'Level',
                            _level,
                            _catalog?.groupLevels ?? [],
                            (v) => setState(() => _level = v),
                          ),
                        ),
                      ],
                    ),
                    const FieldLabel('City'),
                    TextField(
                      controller: _city,
                      decoration: const InputDecoration(hintText: 'e.g. Tunis'),
                    ),
                  ] else ...[
                    const FieldLabel('Phone'),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: '+216 ...'),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'After sign-up, find your space in the list and claim it. We send a code to the email or phone listed for that space.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                  FieldError(_error),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: Text(_loading ? 'Creating…' : 'Create account'),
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

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? AppColors.ink : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(
            children: [
              Icon(icon, color: selected ? Colors.white : AppColors.blue),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
