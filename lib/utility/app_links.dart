import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/event/event_head.dart';
import '../models/info/church_info.dart';
import '../models/info/church_page.dart';
import '../models/info/ctrim_info.dart';
import '../models/info/testimonial_info.dart';
import '../models/user.dart';
import '../models/user_tag.dart';

/// In-app extras when opening a ministry permalink.
///
/// [onEdit] is only used from View Ministries while an area admin is managing
/// the catalogue. Cold links never carry a callback.
class OpenMinistryArgs {
  const OpenMinistryArgs({
    this.tag,
    this.onEdit,
    this.locationId,
  });

  final UserTag? tag;
  final VoidCallback? onEdit;
  final String? locationId;
}

/// In-app extras when opening a post-tag permalink from View Post Tags.
class OpenPostTagArgs {
  const OpenPostTagArgs({this.onEdit});

  final VoidCallback? onEdit;
}

/// Public permalinks and in-app navigation for shareable records.
///
/// Path URLs are the shareable form. Legacy `?postId=` / `?infoPage=` query
/// params still redirect here. Create-post screens use `/posts/new` and
/// `/cell-groups/:id/meetings/new`. Post edit uses `/post/:id/edit`. Other
/// editors, pickers, and admin catalogues stay on [Navigator.push]. Member
/// Personal screens use `/personal/...` paths.
class AppLinks {
  AppLinks._();

  static const String webOrigin = 'https://ctrim.org';

  /// Main shell tabs, in home-page order (Bulletin, CTRIM, Cell Groups,
  /// Devotionals, Personal, Donations).
  ///
  /// One route (`/:homeTab`) owns the section roots so the page key stays
  /// stable and the shell keeps its scroll position when the address changes.
  /// Journal permalinks reuse that same shell page.
  static const int bulletinTab = 0;
  static const int ctrimTab = 1;
  static const int cellGroupsTab = 2;
  static const int devotionalsTab = 3;
  static const int personalTab = 4;
  static const int donationsTab = 5;

  static const List<String> homeTabSegments = <String>[
    'bulletin',
    'ctrim',
    'cell-groups',
    'devotionals',
    'personal',
    'donations',
  ];

  static const ValueKey<String> homeShellPageKey =
      ValueKey<String>('home-shell');

  static const Map<String, String> _legacyInfoIds = {
    'assets/info/ctrim_info/core_values.json': 'core_values',
    'assets/info/ctrim_info/4xd.json': '4xd',
    'assets/info/ctrim_info/cell_group.json': 'cell_group',
    'assets/info/ctrim_info/devotionals.json': 'devotionals',
  };

  static String _seg(String id) => Uri.encodeComponent(id);

  static String postPath(String id) => '/post/${_seg(id)}';

  /// Author or contributor edit URL for an existing post.
  static String postEditPath(String id) => '${postPath(id)}/edit';

  /// New post from a template. [templateId] is required on the live route.
  static String newPostPath({
    required String templateId,
    String? cellGroupId,
    String? parentId,
  }) {
    final params = <String, String>{'template': templateId};
    final cellGroup = cellGroupId?.trim() ?? '';
    if (cellGroup.isNotEmpty) params['cellGroup'] = cellGroup;
    final parent = parentId?.trim() ?? '';
    if (parent.isNotEmpty) params['parent'] = parent;
    return Uri(path: '/posts/new', queryParameters: params).toString();
  }

  static String cellGroupPath(String id) => '/cell-groups/${_seg(id)}';

  static String newCellGroupMeetingPath(String id) =>
      '${cellGroupPath(id)}/meetings/new';

  static String churchPath(String id) => '/churches/${_seg(id)}';

  static String churchPagePath(String churchId, String pageId) =>
      '${churchPath(churchId)}/pages/${_seg(pageId)}';

  static String churchPastorsPath(String churchId) =>
      '${churchPath(churchId)}/pastors';

  static String churchStatisticsPath(String churchId) =>
      '${churchPath(churchId)}/statistics';

  static String infoPath(String id) => '/info/${_seg(id)}';

  static String testimonialPath(String id) => '/testimonials/${_seg(id)}';

  static String personPath(String id) => '/people/${_seg(id)}';

  static const String ministriesPath = '/ministries';

  static String ministryPath(String id, {String? locationId}) {
    final path = '$ministriesPath/${_seg(id)}';
    final location = locationId?.trim() ?? '';
    if (location.isEmpty) return path;
    return '$path?location=${Uri.encodeQueryComponent(location)}';
  }

  static const String donationsPath = '/donations';

  /// My Schedule for the signed-in member.
  static const String personalSchedulePath = '/personal/schedule';

  /// Ministry Schedule (team rota) list.
  static const String personalMinistrySchedulePath =
      '/personal/ministry-schedule';

  static const String personalPostsPath = '/personal/posts';

  static const String personalPeoplePath = '/personal/people';

  static const String personalNotificationsPath = '/personal/notifications';

  static const String personalPostTagsPath = '/personal/post-tags';

  static String personalPostTagPath(String id) =>
      '$personalPostTagsPath/${_seg(id)}';

  /// Share / add-to-home-screen — guests and members.
  static const String personalSharePath = '/personal/share';

  /// Appearance, notifications, share, and legal links — guests and members.
  static const String personalSettingsPath = '/personal/settings';

  /// Personal Surveys home: assigned answers, and surveys this person runs.
  static const String personalSurveysPath = '/personal/surveys';

  /// Devotionals shell, Overview.
  static const String devotionalsPath = '/devotionals';

  /// Devotionals Journal for today. Member-only.
  static const String devotionalsJournalPath = '/devotionals/journal';

  /// One London plan date of the member journal.
  static String devotionalsJournalDayPath(String date) =>
      '$devotionalsJournalPath/${_seg(date)}';

  /// Legacy Personal journal path. Redirects to [devotionalsJournalPath].
  static const String personalDevotionalsPath = '/personal/devotionals';

  /// Legacy dated journal path. Redirects to [devotionalsJournalDayPath].
  static String personalDevotionalDayPath(String date) =>
      '$personalDevotionalsPath/${_seg(date)}';

  /// One assigned survey, or review when the viewer manages it and is not a recipient.
  ///
  /// [review] opens the replies page even when that manager is also a recipient.
  static String personalSurveyPath(String id, {bool review = false}) {
    final path = '$personalSurveysPath/${_seg(id)}';
    return review ? '$path?review=1' : path;
  }

  /// Keeps a stored startup-tab index inside the shell tabs.
  static int clampHomeTab(int index) {
    if (index < 0 || index >= homeTabSegments.length) return ctrimTab;
    return index;
  }

  static String homeTabPath(int index) =>
      '/${homeTabSegments[clampHomeTab(index)]}';

  /// Where a permalink goes when it is the first page and cannot pop.
  ///
  /// A post opens the bulletin, a cell group opens Cell Groups, a church,
  /// topic, or testimonial opens CTRIM, and a person or View Ministries list
  /// opens Personal. A ministry detail steps up to `/ministries`. Nested
  /// Personal pages step up to `/personal` (a post-tag detail steps to the
  /// post-tags list). A nested church page (pastors, statistics, or an extra
  /// page) steps up to that church. A new cell-group meeting steps up to
  /// that group. A new post from a template steps up to the bulletin. A
  /// post edit steps up to that post. The shell itself is already home.
  static String upPath(String path) {
    final uri = Uri.parse(path);
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty);
    final parts = segments.toList();
    if (parts.isEmpty) return homeTabPath(ctrimTab);
    switch (parts.first) {
      case 'post':
        if (parts.length >= 3 && parts[2] == 'edit') {
          return postPath(parts[1]);
        }
        return homeTabPath(bulletinTab);
      case 'posts':
        return homeTabPath(bulletinTab);
      case 'cell-groups':
        if (parts.length >= 4 && parts[2] == 'meetings' && parts[3] == 'new') {
          return cellGroupPath(parts[1]);
        }
        return parts.length >= 2
            ? homeTabPath(cellGroupsTab)
            : homeTabPath(ctrimTab);
      case 'people':
        return homeTabPath(personalTab);
      case 'devotionals':
        if (parts.length >= 3 && parts[1] == 'journal') {
          return devotionalsJournalPath;
        }
        if (parts.length >= 2 && parts[1] == 'journal') {
          return devotionalsPath;
        }
        return homeTabPath(devotionalsTab);
      case 'personal':
        if (parts.length >= 3 && parts[1] == 'post-tags') {
          return personalPostTagsPath;
        }
        if (parts.length >= 3 && parts[1] == 'surveys') {
          return personalSurveysPath;
        }
        if (parts.length >= 2) return homeTabPath(personalTab);
        return homeTabPath(personalTab);
      case 'ministries':
        return parts.length >= 2 ? ministriesPath : homeTabPath(personalTab);
      case 'churches':
        if (parts.length >= 3) return churchPath(parts[1]);
        return homeTabPath(ctrimTab);
      case 'info':
      case 'testimonials':
        return homeTabPath(ctrimTab);
      case 'donations':
        return homeTabPath(donationsTab);
      default:
        return homeTabPath(ctrimTab);
    }
  }

  static int? homeTabIndexForSegment(String segment) {
    final index = homeTabSegments.indexOf(segment);
    return index < 0 ? null : index;
  }

  /// Index when [path] is a shell tab or a Devotionals journal permalink.
  ///
  /// Record links such as `/cell-groups/:id` stay null so they are not
  /// treated as the Cell Groups tab.
  static int? homeTabIndexForPath(String path) {
    final uri = path.startsWith('/') ? Uri(path: path) : Uri.parse(path);
    if (uri.pathSegments.isEmpty) return null;
    if (uri.pathSegments.first == 'devotionals') {
      if (uri.pathSegments.length == 1) return devotionalsTab;
      if (uri.pathSegments.length >= 2 && uri.pathSegments[1] == 'journal') {
        return devotionalsTab;
      }
      return null;
    }
    if (uri.pathSegments.length != 1) return null;
    return homeTabIndexForSegment(uri.pathSegments.first);
  }

  /// Overview is 0. Journal, including a dated journal, is 1.
  static int devotionalsSectionForPath(String path) {
    final uri = path.startsWith('/') ? Uri(path: path) : Uri.parse(path);
    if (uri.pathSegments.length >= 2 &&
        uri.pathSegments.first == 'devotionals' &&
        uri.pathSegments[1] == 'journal') {
      return 1;
    }
    return 0;
  }

  /// London date on `/devotionals/journal/:date`, otherwise null.
  static String? journalDateForPath(String path) {
    final uri = path.startsWith('/') ? Uri(path: path) : Uri.parse(path);
    if (uri.pathSegments.length >= 3 &&
        uri.pathSegments.first == 'devotionals' &&
        uri.pathSegments[1] == 'journal') {
      return Uri.decodeComponent(uri.pathSegments[2]);
    }
    return null;
  }

  /// Old Personal journal links open the Journal section.
  static String? redirectLegacyDevotionalPath(String path) {
    if (path == personalDevotionalsPath) return devotionalsJournalPath;
    const prefix = '$personalDevotionalsPath/';
    if (path.startsWith(prefix) && path.length > prefix.length) {
      return devotionalsJournalDayPath(
        Uri.decodeComponent(path.substring(prefix.length)),
      );
    }
    return null;
  }

  /// Opens the new post after create.
  ///
  /// In-app template start leaves a pageless picker under the create route.
  /// [GoRouter.go] replaces GoRouter pages and can leave that picker covering
  /// the post, so the create page and any pageless routes are popped first.
  static void openCreatedPost(BuildContext context, String id) {
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final current = ModalRoute.of(context);
    if (current != null && !current.isFirst && navigator.canPop()) {
      navigator.pop();
    }
    navigator.popUntil((route) => route.settings is Page || route.isFirst);
    router.go(postPath(id));
  }

  static String postUrl(String id) => '$webOrigin${postPath(id)}';

  static String postEditUrl(String id) => '$webOrigin${postEditPath(id)}';

  static String newPostUrl({
    required String templateId,
    String? cellGroupId,
    String? parentId,
  }) =>
      '$webOrigin${newPostPath(
        templateId: templateId,
        cellGroupId: cellGroupId,
        parentId: parentId,
      )}';

  static String cellGroupUrl(String id) => '$webOrigin${cellGroupPath(id)}';

  static String newCellGroupMeetingUrl(String id) =>
      '$webOrigin${newCellGroupMeetingPath(id)}';

  static String churchUrl(String id) => '$webOrigin${churchPath(id)}';

  static String infoUrl(String id) => '$webOrigin${infoPath(id)}';

  static String testimonialUrl(String id) => '$webOrigin${testimonialPath(id)}';

  static String personUrl(String id) => '$webOrigin${personPath(id)}';

  static String ministriesUrl() => '$webOrigin$ministriesPath';

  static String ministryUrl(String id, {String? locationId}) =>
      '$webOrigin${ministryPath(id, locationId: locationId)}';

  static String donationsUrl() => '$webOrigin$donationsPath';

  static String personalScheduleUrl() => '$webOrigin$personalSchedulePath';

  static String personalMinistryScheduleUrl() =>
      '$webOrigin$personalMinistrySchedulePath';

  static String personalPostsUrl() => '$webOrigin$personalPostsPath';

  static String personalPeopleUrl() => '$webOrigin$personalPeoplePath';

  static String personalNotificationsUrl() =>
      '$webOrigin$personalNotificationsPath';

  static String personalPostTagsUrl() => '$webOrigin$personalPostTagsPath';

  static String personalPostTagUrl(String id) =>
      '$webOrigin${personalPostTagPath(id)}';

  static String personalShareUrl() => '$webOrigin$personalSharePath';

  static String personalSettingsUrl() => '$webOrigin$personalSettingsPath';

  static String personalSurveysUrl() => '$webOrigin$personalSurveysPath';

  static String personalSurveyUrl(String id) =>
      '$webOrigin${personalSurveyPath(id)}';

  /// Maps legacy JSON asset paths (and current document ids) to `/info/:id`.
  static String infoDocumentIdFromPayload(String rawValue) {
    return _legacyInfoIds[rawValue] ?? rawValue;
  }

  /// Maps a browser URI with `?postId=` / `?infoPage=` to a path, or null.
  static String? redirectFromUri(Uri uri) {
    final postId = uri.queryParameters['postId'];
    if (postId != null && postId.isNotEmpty) {
      return postPath(postId);
    }
    final infoPage = uri.queryParameters['infoPage'];
    if (infoPage != null && infoPage.isNotEmpty) {
      return infoPath(infoDocumentIdFromPayload(infoPage));
    }
    return null;
  }

  /// Legacy query redirects, then `/` to the saved startup tab.
  ///
  /// A section address such as `/personal` is left alone so a shared link
  /// wins over the startup tab.
  static String? redirectLocation(Uri uri, {required int preferredHomeTab}) {
    final legacy = redirectFromUri(uri);
    if (legacy != null) return legacy;
    final devotionals = redirectLegacyDevotionalPath(uri.path);
    if (devotionals != null) return devotionals;
    if (uri.path == '/' || uri.path.isEmpty) {
      return homeTabPath(preferredHomeTab);
    }
    return null;
  }

  /// Sends an unknown `/:homeTab` segment to the startup tab.
  static String? redirectHomeTabSegment(
    String segment, {
    required int preferredHomeTab,
  }) {
    if (homeTabIndexForSegment(segment) != null) return null;
    return homeTabPath(preferredHomeTab);
  }

  static Future<T?> openPost<T extends Object?>(
    BuildContext context, {
    required String id,
    EventHead? extra,
  }) {
    return context.push<T>(postPath(id), extra: extra);
  }

  static Future<T?> openPostEdit<T extends Object?>(
    BuildContext context, {
    required String id,
    EventHead? extra,
  }) {
    return context.push<T>(postEditPath(id), extra: extra);
  }

  /// Opens the view permalink after an edit save.
  static void returnToPost(BuildContext context, String id) {
    context.go(postPath(id));
  }

  static Future<T?> openNewPost<T extends Object?>(
    BuildContext context, {
    required String templateId,
    String? cellGroupId,
    String? parentId,
  }) {
    return context.push<T>(
      newPostPath(
        templateId: templateId,
        cellGroupId: cellGroupId,
        parentId: parentId,
      ),
    );
  }

  static Future<T?> openCellGroup<T extends Object?>(
    BuildContext context, {
    required String id,
  }) {
    return context.push<T>(cellGroupPath(id));
  }

  static Future<T?> openNewCellGroupMeeting<T extends Object?>(
    BuildContext context, {
    required String id,
  }) {
    return context.push<T>(newCellGroupMeetingPath(id));
  }

  static Future<T?> openChurch<T extends Object?>(
    BuildContext context, {
    required String id,
    ChurchInfo? church,
  }) {
    final extra = church != null && church.id == id ? church : null;
    return context.push<T>(churchPath(id), extra: extra);
  }

  static Future<T?> openChurchPage<T extends Object?>(
    BuildContext context, {
    required String churchId,
    required String pageId,
    ChurchPage? page,
  }) {
    final extra = page != null && page.churchId == churchId && page.id == pageId
        ? page
        : null;
    return context.push<T>(churchPagePath(churchId, pageId), extra: extra);
  }

  static Future<T?> openChurchPastors<T extends Object?>(
    BuildContext context, {
    required String churchId,
    ChurchInfo? church,
  }) {
    final extra = church != null && church.id == churchId ? church : null;
    return context.push<T>(churchPastorsPath(churchId), extra: extra);
  }

  static Future<T?> openChurchStatistics<T extends Object?>(
    BuildContext context, {
    required String churchId,
    ChurchInfo? church,
  }) {
    final extra = church != null && church.id == churchId ? church : null;
    return context.push<T>(churchStatisticsPath(churchId), extra: extra);
  }

  static Future<T?> openInfo<T extends Object?>(
    BuildContext context, {
    required String id,
    CtrimInfo? info,
  }) {
    final documentId = infoDocumentIdFromPayload(id);
    final extra = info != null && info.id == documentId ? info : null;
    return context.push<T>(infoPath(documentId), extra: extra);
  }

  static Future<T?> openTestimonial<T extends Object?>(
    BuildContext context, {
    required String id,
    TestimonialInfo? testimonial,
  }) {
    final extra =
        testimonial != null && testimonial.id == id ? testimonial : null;
    return context.push<T>(testimonialPath(id), extra: extra);
  }

  /// Opens the Donations shell tab (`/donations`).
  static void openDonations(BuildContext context) {
    context.go(donationsPath);
  }

  static Future<T?> openPerson<T extends Object?>(
    BuildContext context, {
    required String id,
    User? extra,
  }) {
    return context.push<T>(personPath(id), extra: extra);
  }

  static Future<T?> openMinistries<T extends Object?>(BuildContext context) {
    return context.push<T>(ministriesPath);
  }

  static Future<T?> openMinistry<T extends Object?>(
    BuildContext context, {
    required String id,
    UserTag? tag,
    String? locationId,
    VoidCallback? onEdit,
  }) {
    final extra = (tag != null || onEdit != null || locationId != null)
        ? OpenMinistryArgs(tag: tag, onEdit: onEdit, locationId: locationId)
        : null;
    return context.push<T>(
      ministryPath(id, locationId: locationId),
      extra: extra,
    );
  }

  static Future<T?> openPersonalSchedule<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalSchedulePath);
  }

  static Future<T?> openPersonalMinistrySchedule<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalMinistrySchedulePath);
  }

  static Future<T?> openPersonalPosts<T extends Object?>(BuildContext context) {
    return context.push<T>(personalPostsPath);
  }

  static Future<T?> openPersonalPeople<T extends Object?>(
      BuildContext context) {
    return context.push<T>(personalPeoplePath);
  }

  static Future<T?> openPersonalNotifications<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalNotificationsPath);
  }

  static Future<T?> openPersonalPostTags<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalPostTagsPath);
  }

  static Future<T?> openPersonalPostTag<T extends Object?>(
    BuildContext context, {
    required String id,
    VoidCallback? onEdit,
  }) {
    final extra = onEdit != null ? OpenPostTagArgs(onEdit: onEdit) : null;
    return context.push<T>(personalPostTagPath(id), extra: extra);
  }

  static Future<T?> openPersonalShare<T extends Object?>(BuildContext context) {
    return context.push<T>(personalSharePath);
  }

  static Future<T?> openPersonalSettings<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalSettingsPath);
  }

  static Future<T?> openPersonalSurveys<T extends Object?>(
    BuildContext context,
  ) {
    return context.push<T>(personalSurveysPath);
  }

  static Future<T?> openPersonalSurvey<T extends Object?>(
    BuildContext context, {
    required String id,
    bool review = false,
  }) {
    return context.push<T>(personalSurveyPath(id, review: review));
  }

  static void openDevotionals(BuildContext context) {
    context.go(devotionalsPath);
  }

  static void openDevotionalsJournal(
    BuildContext context, {
    String? date,
  }) {
    final day = date?.trim() ?? '';
    context.go(
      day.isEmpty ? devotionalsJournalPath : devotionalsJournalDayPath(day),
    );
  }

  static void openPersonalDevotionals(BuildContext context) {
    openDevotionalsJournal(context);
  }

  static void openPersonalDevotionalDay(
    BuildContext context, {
    required String date,
  }) {
    openDevotionalsJournal(context, date: date);
  }
}
