import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../spots/spot_details_screen.dart';

class DocumentDetailsScreen extends StatefulWidget {
  const DocumentDetailsScreen({super.key, required this.documentId});
  final String documentId;
  @override
  State<DocumentDetailsScreen> createState() => _DocumentDetailsScreenState();
}

class _DocumentDetailsScreenState extends State<DocumentDetailsScreen> {
  bool _downloading = false;

  Future<void> _download(StudyDocument d) async {
    setState(() => _downloading = true);
    final ok = await tryApi(context, () async {
      final file = await api.download(
        '/documents/${d.id}/download',
        d.originalName,
      );
      await OpenFilex.open(file.path);
    });
    if (mounted) setState(() => _downloading = false);
    if (ok && mounted) showMessage(context, 'Saved on your phone');
  }

  Future<void> _delete(StudyDocument d) async {
    if (!await confirmDeleteDocument(context, d)) return;
    if (!mounted) return;
    final ok = await tryApi(context, () => api.delete('/documents/${d.id}'));
    if (ok && mounted) {
      showMessage(context, 'Document deleted');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('Document'),
            Expanded(
              child: Loader<(StudyDocument, Catalog)>(
                load: () async => (
                  StudyDocument.fromJson(
                    (await api.get(
                      '/documents/${widget.documentId}',
                    ))['document'],
                  ),
                  await session.catalog(),
                ),
                builder: (context, data, reload) {
                  final (d, c) = data;
                  final exam = c.exam(d.exam);
                  final track = exam?.track(d.track);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      Text(
                        d.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Pill.specialty(d.subjectName),
                          Pill.level(c.documentTypes[d.type] ?? d.type),
                          Pill.status(d.status),
                        ],
                      ),
                      if (d.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            d.description,
                            style: const TextStyle(fontSize: 16, height: 1.5),
                          ),
                        ),
                      const SizedBox(height: 8),
                      InfoRow(
                        icon: Icons.school_outlined,
                        title: exam?.name ?? d.exam,
                        subtitle: [track?.name ?? d.track, d.year].join(' · '),
                      ),
                      if (d.sessionYear != null)
                        InfoRow(
                          icon: Icons.event_outlined,
                          title: 'Session ${d.sessionYear}',
                        ),
                      InfoRow(
                        icon: Icons.insert_drive_file_outlined,
                        title: d.originalName,
                        subtitle: fileSize(d.size),
                      ),
                      if (d.uploaderName.isNotEmpty)
                        InfoRow(
                          icon: Icons.person_outline,
                          title: 'Shared by ${d.uploaderName}',
                          subtitle: '${d.downloadCount} downloads',
                        ),
                      if (d.status == 'REJECTED') ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.errorFill,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Why it was refused',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.errorText,
                                ),
                              ),
                              for (final r in d.checkReasons)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text('• $r'),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (d.status == 'APPROVED')
                        FilledButton.icon(
                          onPressed: _downloading ? null : () => _download(d),
                          icon: const Icon(Icons.download),
                          label: Text(
                            _downloading ? 'Downloading…' : 'Download and open',
                          ),
                        ),
                      if (d.uploaderId == session.user?.id) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.errorText,
                          ),
                          onPressed: () => _delete(d),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete my document'),
                        ),
                      ],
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

/// "Delete this document?" dialog. Returns true when the user confirms.
Future<bool> confirmDeleteDocument(
  BuildContext context,
  StudyDocument d,
) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Delete this document?'),
      content: Text(
        '"${d.title}" will be removed from Study Spot for everyone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return yes == true;
}
