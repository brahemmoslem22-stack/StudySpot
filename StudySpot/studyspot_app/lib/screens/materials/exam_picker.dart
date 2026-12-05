import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../widgets/common.dart';

/// The choice exam → track → year → subject → type, used for filters and uploads.
class ExamChoice {
  ExamChoice({this.exam, this.track, this.year, this.subject, this.type});
  String? exam, track, year, subject, type;

  ExamChoice copy() => ExamChoice(
    exam: exam,
    track: track,
    year: year,
    subject: subject,
    type: type,
  );
  bool get complete =>
      exam != null &&
      track != null &&
      year != null &&
      subject != null &&
      type != null;

  Map<String, String?> toQuery() => {
    'exam': exam,
    'track': track,
    'year': year,
    'subject': subject,
    'type': type,
  };

  /// Pre-selects the exam/track for a group specialty ("Prépa MP" → engineering exam, MP).
  static ExamChoice fromSpecialty(String? specialty) {
    const map = {
      'Prépa MP': ('concours_ingenieurs', 'MP'),
      'Prépa PC': ('concours_ingenieurs', 'PC'),
      'Prépa PT': ('concours_ingenieurs', 'PT'),
      'Prépa BG': ('concours_ingenieurs', 'BG'),
      'Prépa T': ('concours_ingenieurs', 'T'),
      'Medicine': ('medical_ecn', 'MED'),
      'Pharmacy': ('medical_ecn', 'PHARM'),
      'Dentistry': ('medical_ecn', 'DENT'),
      'Bac': ('bac', null),
    };
    final hit = map[specialty];
    return hit == null ? ExamChoice() : ExamChoice(exam: hit.$1, track: hit.$2);
  }
}

/// Shows the cascade of choices. Each level appears once the previous one is chosen.
class ExamPicker extends StatelessWidget {
  const ExamPicker({
    super.key,
    required this.catalog,
    required this.value,
    required this.onChanged,
    this.allowAll = true,
  });
  final Catalog catalog;
  final ExamChoice value;
  final ValueChanged<ExamChoice> onChanged;

  /// true = filters (each level can be "All"); false = upload form (everything required)
  final bool allowAll;

  Widget _row(
    String title,
    List<(String?, String)> options,
    String? selected,
    void Function(String?) pick,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final o in options)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoicePill(
                    label: o.$2,
                    selected: selected == o.$1,
                    onTap: () => pick(o.$1),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final exam = catalog.exam(value.exam);
    final track = exam?.track(value.track);
    final all = allowAll ? [(null as String?, 'All')] : <(String?, String)>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row(
          'Exam',
          [...all, for (final e in catalog.exams) (e.id, e.name)],
          value.exam,
          (v) => onChanged(ExamChoice(exam: v, type: value.type)),
        ),
        if (exam != null)
          _row(
            'Track',
            [...all, for (final t in exam.tracks) (t.id, t.name)],
            value.track,
            (v) => onChanged(
              ExamChoice(exam: value.exam, track: v, type: value.type),
            ),
          ),
        if (track != null) ...[
          _row(
            'Year',
            [...all, for (final y in track.years) (y, y)],
            value.year,
            (v) => onChanged(value.copy()..year = v),
          ),
          _row(
            'Subject',
            [...all, for (final s in track.subjects.entries) (s.key, s.value)],
            value.subject,
            (v) => onChanged(value.copy()..subject = v),
          ),
        ],
        _row(
          'Type',
          [
            ...all,
            for (final t in catalog.documentTypes.entries) (t.key, t.value),
          ],
          value.type,
          (v) => onChanged(value.copy()..type = v),
        ),
      ],
    );
  }
}
