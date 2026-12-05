import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'exam_picker.dart';

/// Share a document. After upload, the server checks it (AI or reference check)
/// and this screen shows the result.
class UploadDocumentScreen extends StatefulWidget {
  const UploadDocumentScreen({super.key, required this.initial});
  final ExamChoice initial;
  @override
  State<UploadDocumentScreen> createState() => _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends State<UploadDocumentScreen> {
  late ExamChoice _choice = widget.initial.copy();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _sessionYear = TextEditingController();
  File? _file;
  String? _fileName;
  int? _fileSize;
  bool _uploading = false;
  String? _error;
  StudyDocument? _result;
  Timer? _poll;
  Catalog? _catalog;

  bool get _needsYear =>
      _choice.type == 'PAST_PAPER' || _choice.type == 'CORRECTION';

  @override
  void initState() {
    super.initState();
    session.catalog().then((c) => setState(() => _catalog = c));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final path = f?.path;
    if (f == null || path == null) return;
    final file = File(path);
    final size = await file.length();
    if (size > 25 * 1024 * 1024) {
      return setState(() => _error = 'The file is bigger than 25 MB');
    }
    setState(() {
      _file = file;
      _fileName = f.name;
      _fileSize = size;
      _error = null;
    });
  }

  Future<void> _upload() async {
    if (!_choice.complete) {
      return setState(
        () => _error = 'Choose the exam, track, year, subject and type',
      );
    }
    if (_title.text.trim().length < 3) {
      return setState(() => _error = 'Give the document a title');
    }
    if (_needsYear && int.tryParse(_sessionYear.text.trim()) == null) {
      return setState(
        () => _error = 'Enter the exam session year (for example 2024)',
      );
    }
    if (_file == null) {
      return setState(() => _error = 'Choose a PDF, JPEG or PNG file');
    }
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final res = await api.upload(
        '/documents',
        file: _file,
        fields: {
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          ..._choice.toQuery().map((k, v) => MapEntry(k, v ?? '')),
          if (_needsYear) 'sessionYear': _sessionYear.text.trim(),
        },
      );
      setState(() => _result = StudyDocument.fromJson(res['document']));
      _startPolling();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// The check runs on the server; ask for the status every 3 seconds (max ~3 minutes).
  void _startPolling() {
    var tries = 0;
    _poll = Timer.periodic(const Duration(seconds: 3), (t) async {
      tries++;
      try {
        final res = await api.get('/documents/${_result!.id}');
        final doc = StudyDocument.fromJson(res['document']);
        if (!mounted) return;
        setState(() => _result = doc);
        if (doc.status != 'CHECKING' || tries > 60) t.cancel();
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('Share a document'),
            Expanded(child: _result == null ? _form() : _status(_result!)),
          ],
        ),
      ),
    );
  }

  Widget _form() {
    final c = _catalog;
    if (c == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.blueLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Only documents for national exams (concours, ECN, bac, 9ème, 6ème) are accepted. Every file is checked before it is published. If the check is not sure, the file is refused.',
            style: TextStyle(height: 1.4),
          ),
        ),
        ExamPicker(
          catalog: c,
          value: _choice,
          allowAll: false,
          onChanged: (v) => setState(() => _choice = v),
        ),
        if (_needsYear) ...[
          const FieldLabel('Exam session year'),
          TextField(
            controller: _sessionYear,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'e.g. 2024'),
          ),
        ],
        const FieldLabel('Title'),
        TextField(
          controller: _title,
          decoration: const InputDecoration(
            hintText: 'e.g. Analysis – series and integrals',
          ),
        ),
        const FieldLabel('Description'),
        TextField(
          controller: _description,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
        const FieldLabel('File'),
        OutlinedButton.icon(
          onPressed: _pickFile,
          icon: const Icon(Icons.attach_file),
          label: Text(
            _fileName == null
                ? 'Choose a file (PDF, JPEG, PNG · max 25 MB)'
                : '$_fileName · ${fileSize(_fileSize ?? 0)}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        FieldError(_error),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _uploading ? null : _upload,
          child: Text(_uploading ? 'Uploading…' : 'Upload'),
        ),
      ],
    );
  }

  Widget _status(StudyDocument d) {
    final checking = d.status == 'CHECKING';
    final ok = d.status == 'APPROVED';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: checking
                    ? AppColors.sun
                    : (ok ? AppColors.teal : AppColors.coral),
                shape: BoxShape.circle,
              ),
              child: checking
                  ? const Padding(
                      padding: EdgeInsets.all(36),
                      child: CircularProgressIndicator(
                        color: AppColors.ink,
                        strokeWidth: 4,
                      ),
                    )
                  : Icon(
                      ok ? Icons.check_rounded : Icons.close_rounded,
                      size: 56,
                      color: AppColors.ink,
                    ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            checking
                ? 'Checking your document…'
                : (ok ? 'Document published' : 'Document refused'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (checking)
            const Text(
              'This takes a few seconds, up to a minute for scans. You can leave this screen: the result will be in My uploads.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            )
          else if (ok)
            const Text(
              'Thank you! Students preparing the same exam can now download it.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            )
          else
            for (final r in d.checkReasons)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('• $r', style: const TextStyle(height: 1.4)),
              ),
          const Spacer(flex: 2),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
          if (!checking && !ok) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() => _result = null),
              child: const Text('Fix and try again'),
            ),
          ],
        ],
      ),
    );
  }
}
