import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/utility/cell_group_meeting_trail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  EventHead meeting({
    required String id,
    DateTime? eventDate,
    List<String> cellGroupIDs = const ['cg1'],
  }) {
    final head = EventHead(
      id: id,
      title: 'Meeting $id',
      cellGroupIDs: cellGroupIDs,
    );
    if (eventDate != null) head.setEventDate(eventDate);
    return head;
  }

  test('keeps the newest dated meetings for this group', () {
    final picked = CellGroupMeetingTrail.pickRecent(
      cellGroupId: 'cg1',
      limit: 4,
      heads: [
        meeting(id: '1', eventDate: DateTime(2026, 1, 4)),
        meeting(id: '2', eventDate: DateTime(2026, 3, 1)),
        meeting(id: '3', eventDate: DateTime(2026, 2, 8)),
        meeting(id: '10', eventDate: DateTime(2026, 4, 12)),
        meeting(id: '11', eventDate: DateTime(2026, 4, 5)),
        meeting(id: '12', eventDate: DateTime(2026, 3, 29)),
        meeting(
          id: '20',
          eventDate: DateTime(2026, 4, 19),
          cellGroupIDs: ['cg2'],
        ),
        meeting(id: '21'),
      ],
    );

    expect(
      picked.map((head) => head.id).toList(),
      ['10', '11', '12', '2'],
    );
  });

  test('empty group id yields no meetings', () {
    expect(
      CellGroupMeetingTrail.pickRecent(
        cellGroupId: '  ',
        heads: [meeting(id: '1', eventDate: DateTime(2026, 4, 12))],
      ),
      isEmpty,
    );
  });
}
