import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot_app/age.dart';
import 'package:studyspot_app/models/models.dart';
import 'package:studyspot_app/widgets/common.dart';

void main() {
  test('timeText shows 12-hour times', () {
    expect(timeText('17:00'), '5 PM');
    expect(timeText('09:30'), '9:30 AM');
    expect(timeText('00:00'), '12 AM');
  });

  test('scheduleText joins days like the design', () {
    expect(scheduleText([1, 3], '17:00', '19:00'), 'Mon & Wed, 5 PM – 7 PM');
    expect(
      scheduleText([1, 3, 5], '10:00', '12:00'),
      'Mon, Wed & Fri, 10 AM – 12 PM',
    );
  });

  test('fileSize is readable', () {
    expect(fileSize(500), '500 B');
    expect(fileSize(2048), '2 KB');
    expect(fileSize(5 * 1024 * 1024), '5.0 MB');
  });

  test('StudyGroup.fromJson reads API data', () {
    final g = StudyGroup.fromJson({
      'id': 'g1',
      'name': 'Algorithms & Data Structures',
      'specialty': 'Computer Science',
      'level': 'Year 2',
      'days': [1, 3],
      'startTime': '17:00',
      'endTime': '19:00',
      'maxMembers': 4,
      'memberCount': 4,
      'match': 92,
      'ageRange': {'min': 19, 'max': 22},
    });
    expect(g.isFull, true);
    expect(g.match, 92);
    expect(g.ageMin, 19);
    expect(g.days, [1, 3]);
  });

  test('ageOn counts full years and 18 is the minimum', () {
    final now = DateTime(2026, 12, 5);
    expect(ageOn(DateTime(2008, 12, 5), now), 18);
    expect(ageOn(DateTime(2008, 12, 6), now), 17);
    expect(minAge, 18);
    expect(birthDateParam(DateTime(2005, 3, 1)), '2005-03-01');
  });
}
