import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../widgets/common.dart';
import 'document_details_screen.dart';
import 'materials_screen.dart';

/// My shared documents with their check status (checking / approved / refused).
class MyUploadsScreen extends StatelessWidget {
  const MyUploadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TitleBar('My uploads'),
            Expanded(
              child: Loader<(List<StudyDocument>, Catalog)>(
                load: () async => (
                  ((await api.get('/documents/mine'))['documents'] as List)
                      .map((d) => StudyDocument.fromJson(d))
                      .toList(),
                  await session.catalog(),
                ),
                builder: (context, data, reload) {
                  final (docs, catalog) = data;
                  if (docs.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          icon: Icons.upload_file,
                          title: 'You have not shared a document yet',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => DocumentCard(
                      doc: docs[i],
                      typeName:
                          catalog.documentTypes[docs[i].type] ?? docs[i].type,
                      showStatus: true,
                      onDelete: () async {
                        if (!await confirmDeleteDocument(context, docs[i])) {
                          return;
                        }
                        if (!context.mounted) return;
                        if (await tryApi(
                          context,
                          () => api.delete('/documents/${docs[i].id}'),
                        )) {
                          if (context.mounted) {
                            showMessage(context, 'Document deleted');
                          }
                          reload();
                        }
                      },
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                DocumentDetailsScreen(documentId: docs[i].id),
                          ),
                        );
                        reload();
                      },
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
