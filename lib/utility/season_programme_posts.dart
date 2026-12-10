import 'package:flutter/foundation.dart';

import '../firebase/db_managers/event_db_manager.dart';
import '../models/post_tag.dart';
import '../models/post_template.dart';
import '../models/season_programme.dart';
import 'app_context.dart';
import 'event_context.dart';

/// Undated period-parent posts the season wizard and mid-season editor create.
///
/// Dated instances are left to the scheduled function. These writes do not
/// send a push or add a personal activity line.
class SeasonProgrammePosts {
  static const String emptyBody = '[{"insert":"\\n"}]';

  static Future<String> createContainer({
    required AppContext appContext,
    required String authorUserId,
    required String title,
    required String location,
    String? parentId,
    List<String> tagIds = const [],
  }) async {
    final eventContext = EventContext.adding(
      currentUserID: authorUserId,
      parentID: parentId,
    );
    eventContext.applyIsPeriodParent(true);
    eventContext.head.setLocation(location);
    eventContext.head.removeEventDate();
    eventContext.applyTagIDs(tagIds);
    eventContext.setFetchedBody(emptyBody);
    eventContext.program.setAddress('');
    eventContext.program.setMapLink('');

    final newId = await eventContext.addNewPost(
      title: title,
      subtitle: '',
      uid: authorUserId,
      location: location,
      recordActivity: false,
    );

    final parent = parentId?.trim() ?? '';
    if (parent.isNotEmpty) {
      final updated =
          await EventSupplementalDBManager(newId).syncChildrenLinkage(
        childId: newId,
        oldParentId: null,
        newParentId: parent,
        now: DateTime.now(),
      );
      final parentMetadata = updated[parent];
      if (parentMetadata != null) {
        appContext.setMetadata(parent, parentMetadata);
      }
      try {
        await EventSupplementalDBManager(parent).addLogEntry(
          logMessage: "Created related post: '$title'",
          uid: authorUserId,
          ts: DateTime.now(),
        );
      } catch (e, stack) {
        debugPrint('Season programme parent log failed: $e\n$stack');
      }
      try {
        final parentHead = await EventHeadDBManager().fetchHead(parent);
        appContext.addOrUpdatePostHead(parentHead);
      } catch (e, stack) {
        debugPrint('Season programme parent head refresh failed: $e\n$stack');
      }
    }

    final head = await EventHeadDBManager().fetchHead(newId);
    appContext.addNewPostHead(head);
    return newId;
  }

  /// Event-type title is the post tag name. Location comes from the day template.
  static Future<String> createEventType({
    required AppContext appContext,
    required String authorUserId,
    required SeasonProgrammeLine line,
    required String seasonPostId,
    required String fallbackLocation,
    required List<PostTag> tags,
    required List<PostTemplate> templates,
  }) async {
    final tagName = _tagName(tags, line.postTagId);
    final template = _template(templates, line.dayTemplateId);
    final location = template == null || template.location.trim().isEmpty
        ? fallbackLocation
        : template.location.trim();
    return createContainer(
      appContext: appContext,
      authorUserId: authorUserId,
      title: tagName,
      location: location,
      parentId: seasonPostId,
      tagIds: [line.postTagId],
    );
  }

  static String _tagName(List<PostTag> tags, String id) {
    for (final tag in tags) {
      if (tag.id == id && tag.name.trim().isNotEmpty) return tag.name.trim();
    }
    return 'Service';
  }

  static PostTemplate? _template(List<PostTemplate> templates, String id) {
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }
}
