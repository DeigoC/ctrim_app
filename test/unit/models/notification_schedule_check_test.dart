import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/notification_schedule_check.dart';

void main() {
  group('NotificationScheduleCheck', () {
    test('creates a pending check and trims copy fields', () {
      final sendAt = DateTime.utc(2026, 12, 25, 14, 0);
      final check = NotificationScheduleCheck(
        id: 'c1',
        authId: ' auth-1 ',
        scheduleId: ' s1 ',
        postId: ' post-811 ',
        title: ' Sunday Worship ',
        body: ' Coming up ',
        sendAt: sendAt,
      );

      expect(check.authId, 'auth-1');
      expect(check.scheduleId, 's1');
      expect(check.postId, 'post-811');
      expect(check.title, 'Sunday Worship');
      expect(check.body, 'Coming up');
      expect(check.status, NotificationScheduleCheck.pending);
      expect(check.isPending, isTrue);
      expect(check.lastError, isNull);
    });

    test('fromMap parses function stamps and treats unknown status as pending',
        () {
      final sendAt = DateTime.utc(2026, 12, 25, 14, 0);
      final sentAt = DateTime.utc(2026, 12, 25, 14, 0, 8);
      final check = NotificationScheduleCheck.fromMap('c1', {
        'AuthId': 'auth-1',
        'ScheduleId': 's1',
        'PostId': 'post-811',
        'Title': 'Sunday Worship',
        'Body': 'Come along',
        'SendAt': Timestamp.fromDate(sendAt),
        'Status': 'sent',
        'LastError': ' ',
        'SentAt': Timestamp.fromDate(sentAt),
      });

      expect(check.isSent, isTrue);
      expect(check.lastError, isNull);
      expect(check.sendAt.isAtSameMomentAs(sendAt), isTrue);
      expect(check.sentAt!.isAtSameMomentAs(sentAt), isTrue);

      final unknown = NotificationScheduleCheck.fromMap('c2', {
        'AuthId': 'auth-1',
        'PostId': 'post-811',
        'Title': 'Sunday Worship',
        'Body': 'Come along',
        'SendAt': Timestamp.fromDate(sendAt),
        'Status': 'queued',
      });
      expect(unknown.isPending, isTrue);
    });

    test('toCreateJson writes pending fields and omits send stamps', () {
      final check = NotificationScheduleCheck(
        id: 'c1',
        authId: 'auth-1',
        postId: 'post-811',
        title: 'Sunday Worship',
        body: 'Come along',
        sendAt: DateTime.utc(2026, 12, 25, 14, 0),
        status: NotificationScheduleCheck.sent,
        lastError: 'nope',
        sentAt: DateTime.utc(2026, 12, 25, 14, 1),
      );

      final json = check.toCreateJson();
      expect(json['Status'], 'pending');
      expect(json['AuthId'], 'auth-1');
      expect(json.containsKey('ScheduleId'), isFalse);
      expect(json.containsKey('LastError'), isFalse);
      expect(json.containsKey('SentAt'), isFalse);
      expect(json['SendAt'], isA<Timestamp>());
    });
  });
}
