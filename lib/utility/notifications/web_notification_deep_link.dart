import '../app_links.dart';

/// Reads and clears notification deep-link query params from the browser URL,
/// and unwraps FCM click payloads (`FCM_MSG.data`).
class WebNotificationDeepLink {
  WebNotificationDeepLink._();

  static const String openKindPost = 'post';
  static const String openKindInfo = 'info';
  static const String openKindSurvey = 'survey';
  static const String openKindDevotional = 'devotional';

  static bool _nonEmpty(Map<String, dynamic> data, String key) {
    final value = data[key]?.toString() ?? '';
    return value.isNotEmpty;
  }

  static Map<String, dynamic> _stringKeyed(Map<dynamic, dynamic> raw) {
    return {
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };
  }

  static bool wantsSurveyReview(Map<String, dynamic> data) {
    final value = data['SurveyReview']?.toString().trim().toLowerCase() ?? '';
    return value == '1' || value == 'true';
  }

  static bool wantsDevotionalJournal(Map<String, dynamic> data) {
    final value = data['Devotional']?.toString().trim().toLowerCase() ?? '';
    return value == '1' || value == 'true';
  }

  static bool hasNavigableTarget(Map<String, dynamic> data) {
    return _nonEmpty(data, 'PostID') ||
        _nonEmpty(data, 'InfoPage') ||
        _nonEmpty(data, 'SurveyID') ||
        wantsDevotionalJournal(data);
  }

  /// `post`, `info`, `survey`, `devotional`, or null when the payload has no page.
  static String? openActionKind(Map<String, dynamic> data) {
    if (_nonEmpty(data, 'PostID')) return openKindPost;
    if (_nonEmpty(data, 'InfoPage')) return openKindInfo;
    if (_nonEmpty(data, 'SurveyID')) return openKindSurvey;
    if (wantsDevotionalJournal(data)) return openKindDevotional;
    return null;
  }

  /// Unwraps FCM's `FCM_MSG` envelope so `PostID` / `InfoPage` / `SurveyID` /
  /// `Devotional` sit at the top level. Native `RemoteMessage.data` is already flat.
  static Map<String, dynamic> extractAppData(Map<dynamic, dynamic>? raw) {
    if (raw == null || raw.isEmpty) return const {};

    final asStringKeys = _stringKeyed(raw);
    if (hasNavigableTarget(asStringKeys)) {
      return asStringKeys;
    }

    final fcm = asStringKeys['FCM_MSG'];
    if (fcm is Map) {
      final fcmMap = _stringKeyed(fcm);
      final nested = fcmMap['data'];
      if (nested is Map) {
        final dataMap = _stringKeyed(nested);
        if (hasNavigableTarget(dataMap)) return dataMap;
      }
      if (hasNavigableTarget(fcmMap)) return fcmMap;
    }
    return asStringKeys;
  }

  /// Maps URL query params (`postId`, `infoPage`) to FCM-style data keys.
  static Map<String, String> paramsFromQuery(Map<String, String> query) {
    final result = <String, String>{};
    final postId = query['postId'];
    final infoPage = query['infoPage'];
    if (postId != null && postId.isNotEmpty) {
      result['PostID'] = postId;
    }
    if (infoPage != null && infoPage.isNotEmpty) {
      result['InfoPage'] = infoPage;
    }
    return result;
  }

  /// Path the service worker opens on a cold-start click (`/post/:id` …).
  static String pathFromData(Map<String, dynamic> data) {
    final appData = extractAppData(data);
    final postId = appData['PostID']?.toString() ?? '';
    if (postId.isNotEmpty) {
      return AppLinks.postPath(postId);
    }
    final infoPage = appData['InfoPage']?.toString() ?? '';
    if (infoPage.isNotEmpty) {
      return AppLinks.infoPath(AppLinks.infoDocumentIdFromPayload(infoPage));
    }
    final surveyId = appData['SurveyID']?.toString() ?? '';
    if (surveyId.isNotEmpty) {
      return AppLinks.personalSurveyPath(
        surveyId,
        review: wantsSurveyReview(appData),
      );
    }
    if (wantsDevotionalJournal(appData)) {
      return AppLinks.personalDevotionalsPath;
    }
    return '/';
  }

  /// Launch query params are owned by [AppLinks.redirectFromUri].
  static Map<String, String> consumeLaunchParams() => const {};
}
