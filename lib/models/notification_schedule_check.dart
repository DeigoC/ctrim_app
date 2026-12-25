import 'package:cloud_firestore/cloud_firestore.dart';

/// Timed self-check stored in `notification_schedule_checks/{id}`.
///
/// The hub writes a pending row. The scheduled function stamps the send
/// result. These documents are not part of the session store.
class NotificationScheduleCheck {
  NotificationScheduleCheck({
    required String id,
    required String authId,
    String? scheduleId,
    required String postId,
    required String title,
    required String body,
    required DateTime sendAt,
    String status = pending,
    String? lastError,
    DateTime? sentAt,
  }) {
    _id = id;
    _authId = authId.trim();
    _scheduleId = _blankToNull(scheduleId);
    _postId = postId.trim();
    _title = title.trim();
    _body = body.trim();
    _sendAt = sendAt.toUtc();
    _status = _normalizeStatus(status);
    _lastError = _blankToNull(lastError);
    _sentAt = sentAt?.toUtc();
  }

  NotificationScheduleCheck.fromMap(
    final String id,
    final Map<String, dynamic> data,
  ) {
    _id = id;
    _authId = (data['AuthId'] as String? ?? '').trim();
    _scheduleId = _blankToNull(data['ScheduleId'] as String?);
    _postId = (data['PostId'] as String? ?? '').trim();
    _title = (data['Title'] as String? ?? '').trim();
    _body = (data['Body'] as String? ?? '').trim();
    _sendAt = _parseDateTime(data['SendAt']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    _status = _normalizeStatus(data['Status'] as String?);
    _lastError = _blankToNull(data['LastError']?.toString());
    _sentAt = _parseDateTime(data['SentAt']);
  }

  static const String pending = 'pending';
  static const String sent = 'sent';
  static const String failed = 'failed';

  late final String _id;
  late final String _authId;
  String? _scheduleId;
  late final String _postId;
  late final String _title;
  late final String _body;
  late final DateTime _sendAt;
  late final String _status;
  String? _lastError;
  DateTime? _sentAt;

  static String? _blankToNull(final String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _normalizeStatus(final String? raw) {
    final value = raw?.trim() ?? '';
    if (value == sent || value == failed) return value;
    return pending;
  }

  static DateTime? _parseDateTime(final dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    return null;
  }

  /// Fields the hub may create. Send result stays with the function.
  Map<String, Object?> toCreateJson() {
    return {
      'AuthId': _authId,
      if (_scheduleId != null) 'ScheduleId': _scheduleId,
      'PostId': _postId,
      'Title': _title,
      'Body': _body,
      'SendAt': Timestamp.fromDate(_sendAt),
      'Status': pending,
    };
  }

  String get id => _id;
  String get authId => _authId;
  String? get scheduleId => _scheduleId;
  String get postId => _postId;
  String get title => _title;
  String get body => _body;
  DateTime get sendAt => _sendAt;
  String get status => _status;
  String? get lastError => _lastError;
  DateTime? get sentAt => _sentAt;
  bool get isPending => _status == pending;
  bool get isSent => _status == sent;
  bool get isFailed => _status == failed;
}
