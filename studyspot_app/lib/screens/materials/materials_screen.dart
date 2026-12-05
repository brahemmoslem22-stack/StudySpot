import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'document_details_screen.dart';
import 'exam_picker.dart';
import 'my_uploads_screen.dart';
import 'upload_document_screen.dart';

/// National-exam documents: browse with filters, download, share.
class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({
    super.key,
    this.standalone = false,
    this.specialtyHint,
  });
  final bool standalone; // opened from a group (with a back button)
  final String? specialtyHint;
  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final _search = TextEditingController();
  late ExamChoice _choice = ExamChoice.fromSpecialty(
    widget.specialtyHint ?? session.user?.specialty,
  );
  bool _showFilters = false;
  Catalog? _catalog;
  Future<List<StudyDocument>>? _future;

  @override
  void initState() {
    super.initState();
    session.catalog().then((c) => setState(() => _catalog = c));
    _reload();
  }

  void _reload() {
    setState(() {
      _future = api
          .get(
            '/documents',
            query: {..._choice.toQuery(), 'q': _search.text.trim()},
          )
          .then(
            (res) => (res['documents'] as List)
                .map((d) => StudyDocument.fromJson(d))
                .toList(),
          );
    });
  }

  String _summary() {
    final c = _catalog;
    if (c == null) return '';
    final exam = c.exam(_choice.exam);
    final track = exam?.track(_choice.track);
    return [
      exam?.name ?? 'All exams',
      if (track != null) track.name,
      if (_choice.year != null) _choice.year!,
      if (_choice.subject != null && track != null)
        track.subjects[_choice.subject] ?? '',
      if (_choice.type != null) c.documentTypes[_choice.type] ?? '',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.sun,
        foregroundColor: AppColors.ink,
        shape: const StadiumBorder(),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => UploadDocumentScreen(initial: _choice),
            ),
          );
          _reload();
        },
        icon: const Icon(Icons.upload_file),
        label: const Text(
          'Share a document',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  if (widget.standalone)
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: BackSquare(),
                    ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Materials',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Documents for national exams only',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyUploadsScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.history),
                    label: const Text('My uploads'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onSubmitted: (_) => _reload(),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search a title',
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
                    color: _showFilters ? AppColors.ink : AppColors.blue,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() => _showFilters = !_showFilters),
                      child: const SizedBox(
                        width: 58,
                        height: 58,
                        child: Icon(Icons.tune, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_showFilters && _catalog != null)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.42,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ExamPicker(
                    catalog: _catalog!,
                    value: _choice,
                    onChanged: (c) {
                      _choice = c;
                      _reload();
                    },
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  _summary(),
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<StudyDocument>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return EmptyState(
                      icon: Icons.cloud_off,
                      title: 'Could not load documents',
                      message: snap.error.toString(),
                      action: OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Try again'),
                      ),
                    );
                  }
                  final docs = snap.data!;
                  if (docs.isEmpty) {
                    return const EmptyState(
                      icon: Icons.menu_book_outlined,
                      title: 'No document here yet',
                      message: 'Be the first to share one!',
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => DocumentCard(
                        doc: docs[i],
                        typeName:
                            _catalog?.documentTypes[docs[i].type] ??
                            docs[i].type,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  DocumentDetailsScreen(documentId: docs[i].id),
                            ),
                          );
                          _reload();
                        },
                      ),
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

class DocumentCard extends StatelessWidget {
  const DocumentCard({
    super.key,
    required this.doc,
    required this.typeName,
    this.onTap,
    this.showStatus = false,
    this.onDelete,
  });
  final StudyDocument doc;
  final String typeName;
  final VoidCallback? onTap;
  final bool showStatus;
  final VoidCallback? onDelete; // shows a delete button (my uploads)

  @override
  Widget build(BuildContext context) {
    final icon = switch (doc.type) {
      'PAST_PAPER' => Icons.assignment_outlined,
      'CORRECTION' => Icons.fact_check_outlined,
      'TD' => Icons.edit_note,
      _ => Icons.menu_book_outlined,
    };
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.teal,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.ink),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill.specialty(doc.subjectName),
                    Pill.level(
                      doc.sessionYear != null
                          ? '$typeName ${doc.sessionYear}'
                          : typeName,
                    ),
                    if (showStatus) Pill.status(doc.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${doc.uploaderName.isEmpty ? '' : '${doc.uploaderName} · '}${fileSize(doc.size)} · ${doc.downloadCount} downloads',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.errorText,
              ),
            ),
        ],
      ),
    );
  }
}
