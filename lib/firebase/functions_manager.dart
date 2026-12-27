import 'package:cloud_functions/cloud_functions.dart';

import '../utility/notifications/notification_debug.dart';
import '../utility/notifications/notification_send_result.dart';
import 'messaging_manager.dart';

class CloudFunctionManager {
  static final _inst = FirebaseFunctions.instanceFor(region: 'europe-west1');

  CloudFunctionManager();

  /// Send to native topic subscribers plus web tokens stored for [topic] in Firestore.
  Future<NotificationSendResult> sendToTopic({
    required String topic,
    required String title,
    required String body,
    required Map<String, String> data,
    String? androidImage,
    String? iOSImage,
  }) async {
    NotificationDebug.section('sendToTopic → send_to_topic');
    NotificationDebug.log('topic=$topic title=$title');

    final dataStrings = _convertMapToKeyValueStrings(data);
    final callParams = {
      'Title': title,
      'Body': body,
      'DataKeys': dataStrings[0],
      'DataValues': dataStrings[1],
      'Topic': topic,
      'iOSImage': iOSImage ?? '',
      'AndroidImage': androidImage ?? '',
    };

    Object? topicError;
    var topicSent = false;
    try {
      await _callCloudFunction('send_to_topic', callParams);
      topicSent = true;
    } catch (e) {
      topicError = e;
      NotificationDebug.error(
          'send_to_topic failed; still trying web tokens', e);
    }

    final webResult = await _sendToWebTokens(
      topic: topic,
      title: title,
      body: body,
      data: data,
      androidImage: androidImage,
      iOSImage: iOSImage,
    );

    if (!topicSent && webResult.successCount == 0) {
      throw topicError ?? StateError('Failed to send broadcast');
    }

    return NotificationSendResult(
      topicSent: topicSent,
      successCount: webResult.successCount,
      failureCount: webResult.failureCount + (topicSent ? 0 : 1),
      invalidTokenCount: webResult.invalidTokenCount,
      webRecipientCount: webResult.webRecipientCount,
    );
  }

  Future<NotificationSendResult> sendMessageToSelectedTokens({
    required List<String> tokens,
    required String title,
    required String body,
    required Map<String, String> data,
    String? androidImage,
    String? iOSImage,
  }) async {
    if (tokens.isEmpty) {
      NotificationDebug.warn('sendMessageToSelectedTokens: empty token list');
      return const NotificationSendResult(skippedEmpty: true);
    }

    final uniqueTokens = tokens.toSet().toList();
    final dataStrings = _convertMapToKeyValueStrings(data);
    final callParams = {
      'Title': title,
      'Body': body,
      'DataKeys': dataStrings[0],
      'DataValues': dataStrings[1],
      'Tokens': uniqueTokens.join(','),
      'iOSImage': iOSImage ?? '',
      'AndroidImage': androidImage ?? '',
    };

    NotificationDebug.section('sendMessageToSelectedTokens');
    NotificationDebug.log('${uniqueTokens.length} token(s), title=$title');
    for (final t in uniqueTokens) {
      NotificationDebug.token('  recipient', t);
    }

    final raw = await _callCloudFunction(
        'send_notification_to_multiple_tokens', callParams);
    return _parseSendResult(raw, fallbackSuccess: uniqueTokens.length);
  }

  Future<NotificationSendResult> _sendToWebTokens({
    required String topic,
    required String title,
    required String body,
    required Map<String, String> data,
    String? androidImage,
    String? iOSImage,
  }) async {
    try {
      NotificationDebug.section('_sendToWebTokens');
      NotificationDebug.log('topic=$topic');

      final webTokens = await MessagingManager.getWebTokensForTopic(topic);
      if (webTokens.isEmpty) {
        NotificationDebug.warn('No web tokens for topic "$topic"');
        return const NotificationSendResult();
      }

      final result = await sendMessageToSelectedTokens(
        tokens: webTokens,
        title: title,
        body: body,
        data: data,
        androidImage: androidImage,
        iOSImage: iOSImage,
      );
      return NotificationSendResult(
        successCount: result.successCount,
        failureCount: result.failureCount,
        invalidTokenCount: result.invalidTokenCount,
        webRecipientCount: webTokens.length,
        skippedEmpty: result.skippedEmpty,
      );
    } catch (e) {
      NotificationDebug.error('Error sending to web tokens', e);
      return const NotificationSendResult(failureCount: 1);
    }
  }

  Future<Map<String, dynamic>> _callCloudFunction(
    String name,
    Map<String, String> callParams,
  ) async {
    try {
      final callable = _inst.httpsCallable(name);
      final result = await callable.call(callParams);
      NotificationDebug.log('$name result: ${result.data}');
      final data = result.data;
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return {};
    } catch (e) {
      NotificationDebug.error('$name failed', e);
      rethrow;
    }
  }

  /// User-facing text for a Cloud Functions / FCM send failure.
  static String callableError(Object error) {
    if (error is FirebaseFunctionsException) {
      final message = error.message?.trim();
      if (message != null && message.isNotEmpty) {
        return message;
      }
      return error.code;
    }
    return error.toString();
  }

  NotificationSendResult _parseSendResult(
    Map<String, dynamic> raw, {
    required int fallbackSuccess,
  }) {
    final success = _asInt(raw['success_count']) ?? fallbackSuccess;
    final failure = _asInt(raw['failure_count']) ?? 0;
    final invalid = _asInt(raw['invalid_token_count']) ?? 0;
    return NotificationSendResult(
      successCount: success,
      failureCount: failure,
      invalidTokenCount: invalid,
    );
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  /// Sync supplemental user roles from the saved event program (Phase 4 CF).
  Future<void> syncUserRolesForPost({
    required String postId,
    List<String> removedUserIds = const [],
  }) async {
    try {
      NotificationDebug.section('syncUserRolesForPost');
      NotificationDebug.log('postId=$postId removed=${removedUserIds.length}');
      final callable = _inst.httpsCallable('sync_user_roles_for_post');
      final result = await callable.call({
        'PostID': postId,
        'RemovedUIDs': removedUserIds.join(','),
      });
      NotificationDebug.log('sync_user_roles_for_post result: ${result.data}');
    } catch (e) {
      NotificationDebug.error('sync_user_roles_for_post failed', e);
    }
  }

  /// Creates a placeholder volunteer profile via Admin SDK (server-enforced fields).
  Future<Map<String, dynamic>> createPlaceholderUser({
    required String forename,
    required String surname,
    String location = 'Belfast',
    String? postId,
    String? cellGroupId,
  }) async {
    final callable = _inst.httpsCallable('create_placeholder_user');
    final result = await callable.call({
      'Forename': forename,
      'Surname': surname,
      'Location': location,
      if (postId != null && postId.isNotEmpty) 'PostID': postId,
      if (cellGroupId != null && cellGroupId.isNotEmpty)
        'CellGroupID': cellGroupId,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('create_placeholder_user returned no data');
  }

  /// Links Auth on a volunteer profile; clears [IsPlaceholder].
  /// Creator, cell-group leader of a containing group, or area admin.
  Future<Map<String, dynamic>> linkUserAuth({
    required String userId,
    required String authId,
    bool isLeader = false,
    bool isAreaAdmin = false,
  }) async {
    final callable = _inst.httpsCallable('link_user_auth');
    final result = await callable.call({
      'UserID': userId,
      'AuthID': authId,
      'IsLeader': isLeader,
      'IsAreaAdmin': isAreaAdmin,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('link_user_auth returned no data');
  }

  /// Name-only update on an unlinked placeholder (creator or cell-group leader).
  Future<Map<String, dynamic>> updatePlaceholderNames({
    required String userId,
    required String forename,
    required String surname,
  }) async {
    final callable = _inst.httpsCallable('update_placeholder_names');
    final result = await callable.call({
      'UserID': userId,
      'Forename': forename,
      'Surname': surname,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('update_placeholder_names returned no data');
  }

  /// One-shot: empty AuthID users → IsPlaceholder true (area admin). Remove UI after use.
  Future<int> backfillPlaceholderFlags() async {
    final callable = _inst.httpsCallable('backfill_placeholder_flags');
    final result = await callable.call(<String, dynamic>{});
    final data = result.data;
    if (data is Map) {
      final updated = data['updated'];
      if (updated is int) return updated;
      if (updated is num) return updated.toInt();
    }
    return 0;
  }

  /// Area admin: create missing dated posts for one season, or one service line.
  ///
  /// The Cloud Function uses the same writer as the daily fill. It does not
  /// send a push. [postTagId] empty fills every enabled line.
  Future<Map<String, dynamic>> fillSeasonProgrammeNow({
    required String seasonId,
    String? postTagId,
  }) async {
    final callable = _inst.httpsCallable(
      'fill_season_programme_now',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 300)),
    );
    final result = await callable.call({
      'SeasonID': seasonId.trim(),
      if (postTagId != null && postTagId.trim().isNotEmpty)
        'PostTagId': postTagId.trim(),
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('fill_season_programme_now returned no data');
  }

  /// Listed survey managers and area admins: remind people who have not submitted.
  Future<Map<String, dynamic>> remindSurveyUnsubmitted({
    required String surveyId,
  }) async {
    final callable = _inst.httpsCallable('remind_survey_unsubmitted');
    final result = await callable.call({
      'SurveyID': surveyId.trim(),
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('remind_survey_unsubmitted returned no data');
  }

  /// Area admin: forward a placeholder onto an existing non-placeholder profile.
  ///
  /// Rewrites volunteer IDs across posts, attendance, cell groups, templates,
  /// and related indexes, then deletes the placeholder document.
  Future<Map<String, dynamic>> mergePlaceholderIntoUser({
    required String placeholderUserId,
    required String survivorUserId,
    bool dryRun = false,
  }) async {
    final callable = _inst.httpsCallable('merge_placeholder_into_user');
    final result = await callable.call({
      'PlaceholderUserID': placeholderUserId,
      'SurvivorUserID': survivorUserId,
      'DryRun': dryRun,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('merge_placeholder_into_user returned no data');
  }

  /// Signed-in member: set their own devotionals reminder clock.
  Future<Map<String, dynamic>> setDevotionalReminder({
    required bool enabled,
    required String time,
  }) async {
    final callable = _inst.httpsCallable('set_devotional_reminder');
    final result = await callable.call(<String, dynamic>{
      'ReminderEnabled': enabled,
      'ReminderTime': time,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('set_devotional_reminder returned no data');
  }

  /// Signed-in member: opt in to the Personal journal after the start gate.
  Future<Map<String, dynamic>> optInDevotional() async {
    final callable = _inst.httpsCallable('opt_in_devotional');
    final result = await callable.call(<String, dynamic>{});
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('opt_in_devotional returned no data');
  }

  /// Area admin: set the church reading-plan start, then fill days through today.
  Future<Map<String, dynamic>> setDevotionalPlanStart({
    required int startBookIndex,
    required int startChapter,
    required String startDate,
  }) async {
    final callable = _inst.httpsCallable('set_devotional_plan_start');
    final result = await callable.call({
      'StartBookIndex': startBookIndex,
      'StartChapter': startChapter,
      'StartDate': startDate,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('set_devotional_plan_start returned no data');
  }

  /// Area admin: set today's chapter. Past stored days stay as they are.
  Future<Map<String, dynamic>> rebaseDevotionalPlan({
    required int bookIndex,
    required int chapter,
  }) async {
    final callable = _inst.httpsCallable('rebase_devotional_plan');
    final result = await callable.call({
      'BookIndex': bookIndex,
      'Chapter': chapter,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('rebase_devotional_plan returned no data');
  }

  /// Refresh listed-leader note access for one person or one cell group.
  Future<Map<String, dynamic>> refreshDevotionalNoteReaders({
    String? userId,
    String? cellGroupId,
  }) async {
    final callable = _inst.httpsCallable('refresh_devotional_note_readers');
    final result = await callable.call(<String, dynamic>{
      if (userId != null && userId.isNotEmpty) 'UserId': userId,
      if (cellGroupId != null && cellGroupId.isNotEmpty)
        'CellGroupId': cellGroupId,
    });
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('refresh_devotional_note_readers returned no data');
  }

  /// Area admin: write any missing plan days through today. Same writer as cron.
  Future<Map<String, dynamic>> advanceDevotionalPlanNow() async {
    final callable = _inst.httpsCallable('advance_devotional_plan_now');
    final result = await callable.call(<String, dynamic>{});
    final data = result.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('advance_devotional_plan_now returned no data');
  }

  List<String> _convertMapToKeyValueStrings(Map<String, String> data) {
    if (data.isEmpty) {
      return ['', ''];
    }

    String dataKeys = '';
    String dataValues = '';
    for (final element in data.entries) {
      dataKeys += '${element.key},';
      dataValues += '${element.value},';
    }
    return [
      dataKeys.substring(0, dataKeys.length - 1),
      dataValues.substring(0, dataValues.length - 1),
    ];
  }
}
