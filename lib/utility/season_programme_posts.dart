import 'package:flutter/foundation.dart';

import '../firebase/db_managers/event_db_manager.dart';
import '../firebase/db_managers/season_programme_db_manager.dart';
import '../models/event/event_head.dart';
import '../models/post_tag.dart';
import '../models/post_template.dart';
import '../models/season_programme.dart';
import 'app_context.dart';
import 'event_context.dart';
import 'post_template_mapper.dart';
import 'season_programme_wiring.dart';

/// Undated period-parent posts the season wizard and mid-season editor create.
///
/// Dated instances are left to the fill function (on demand or the morning
/// job). These writes do not send a push or add a personal activity line.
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

    return publish(
      appContext: appContext,
      eventContext: eventContext,
      authorUserId: authorUserId,
      title: title,
      subtitle: '',
      location: location,
      parentId: parentId,
    );
  }

  /// Writes [eventContext] as an undated container and links it under [parentId].
  ///
  /// No push and no personal activity line. The parent still gets a related-post
  /// log, matching a container created by hand.
  static Future<String> publish({
    required AppContext appContext,
    required EventContext eventContext,
    required String authorUserId,
    required String title,
    required String subtitle,
    required String location,
    String? parentId,
  }) async {
    final newId = await eventContext.addNewPost(
      title: title,
      subtitle: subtitle,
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

  /// Children of [parentId], title order. Missing children are skipped.
  static Future<List<EventHead>> childHeads(final String parentId) async {
    final id = parentId.trim();
    if (id.isEmpty) return const [];
    final metadata = await EventSupplementalDBManager(id).fetchMetadata();
    final heads = await EventHeadDBManager()
        .fetchExistingHeadsFromList(metadata.childrenPostIDs);
    heads.sort((a, b) => a.title.compareTo(b.title));
    return heads;
  }

  /// Undated period parents under [parentId]. These are the attach choices.
  static Future<List<EventHead>> attachCandidates(final String parentId) async {
    final heads = await childHeads(parentId);
    return [
      for (final head in heads)
        if (SeasonProgrammeWiring.canListForAttach(
          isPeriodParent: head.isPeriodParent,
          hasEventDate: head.hasEventDate,
        ))
          head,
    ];
  }

  /// Writes [title] onto the linked season post when Keep / Attach saves a
  /// lasting rename. No-op when the post is missing or already matches.
  static Future<void> syncSeasonPostTitle({
    required String postId,
    required String title,
    AppContext? appContext,
  }) async {
    final id = postId.trim();
    final next = title.trim();
    if (id.isEmpty || next.isEmpty) return;
    final head = await EventHeadDBManager().fetchHeadIfExists(id);
    if (head == null) return;
    final writeThrough = SeasonProgrammeWiring.seasonPostTitleWriteThrough(
      registryTitle: next,
      postTitle: head.title,
    );
    if (writeThrough == null) return;
    head.setTitle(writeThrough);
    await EventHeadDBManager().updateHead(head);
    appContext?.addOrUpdatePostHead(head);
  }

  /// Updates each season's denorm [Title] when its season post was renamed
  /// outside Season programmes. Missing posts are left alone.
  static Future<List<SeasonProgramme>> refreshTitleDenorms(
    List<SeasonProgramme> seasons, {
    SeasonProgrammeDBManager? db,
  }) async {
    final ids = <String>[
      for (final season in seasons)
        if (season.seasonPostId != null) season.seasonPostId!,
    ];
    if (ids.isEmpty) return List<SeasonProgramme>.from(seasons);

    final heads =
        await EventHeadDBManager().fetchExistingHeadsFromList(ids);
    final byId = {for (final head in heads) head.id: head};
    final writer = db ?? SeasonProgrammeDBManager();
    final refreshed = <SeasonProgramme>[];

    for (final season in seasons) {
      final postId = season.seasonPostId;
      if (postId == null) {
        refreshed.add(season);
        continue;
      }
      final head = byId[postId];
      final next = head == null
          ? null
          : SeasonProgrammeWiring.titleDenormIfStale(
              registryTitle: season.title,
              postTitle: head.title,
            );
      if (next == null) {
        refreshed.add(season);
        continue;
      }
      season.setTitle(next);
      try {
        await writer.updateConfig(season);
      } catch (e, stack) {
        debugPrint('Season title denorm refresh failed: $e\n$stack');
      }
      refreshed.add(season);
    }
    return refreshed;
  }

  /// Refuses a post that is dated, not a period parent, or filed under
  /// another parent. Does not change the post.
  static Future<SeasonAttachRefusal?> refusalFor({
    required String postId,
    required String requiredParentId,
  }) async {
    final head = await EventHeadDBManager().fetchHeadIfExists(postId);
    if (head == null) return SeasonAttachRefusal.missing;
    try {
      final metadata = await EventSupplementalDBManager(postId).fetchMetadata();
      return SeasonProgrammeWiring.refusal(
        isPeriodParent: head.isPeriodParent,
        hasEventDate: head.hasEventDate,
        parentId: metadata.parentID,
        requiredParentId: requiredParentId,
      );
    } catch (e, stack) {
      debugPrint('Season attach check failed: $e\n$stack');
      return SeasonAttachRefusal.missing;
    }
  }

  /// Event-type container from the resolved template, or the tag-name shell.
  ///
  /// Location comes from the container template when it has one, otherwise
  /// the day template. Dated children already on an attached post are not
  /// touched; this method only creates.
  static Future<String> createEventType({
    required AppContext appContext,
    required String authorUserId,
    required SeasonProgrammeLine line,
    required String seasonPostId,
    required String fallbackLocation,
    required List<PostTag> tags,
    required List<PostTemplate> templates,
  }) async {
    final tag = _tag(tags, line.postTagId);
    final day = _template(templates, line.dayTemplateId);
    final resolved = SeasonProgrammeWiring.resolveContainerTemplateId(
      lineOverride: line.containerTemplateId,
      tagDefault: tag?.containerTemplateId,
    );
    final container = resolved == null ? null : _template(templates, resolved);
    final title = SeasonProgrammeWiring.containerTitle(
      tagName: tag?.name ?? '',
      templateTitle: container?.title,
    );
    final location = SeasonProgrammeWiring.containerLocation(
      containerLocation: container?.location,
      dayLocation: day?.location,
      fallback: fallbackLocation,
    );
    if (container == null) {
      return createContainer(
        appContext: appContext,
        authorUserId: authorUserId,
        title: title,
        location: location,
        parentId: seasonPostId,
        tagIds: [line.postTagId],
      );
    }

    final eventContext = PostTemplateMapper.mapTemplateToEventContext(
      template: container,
      currentUserID: authorUserId,
      parentID: seasonPostId,
    );
    eventContext.applyIsPeriodParent(true);
    eventContext.head.removeEventDate();
    eventContext.head.setTitle(title);
    eventContext.head.setLocation(location);
    eventContext.applyTagIDs(
      SeasonProgrammeWiring.containerTagIds(
        templateTagIds: container.tagIDs,
        lineTagId: line.postTagId,
      ),
    );
    return publish(
      appContext: appContext,
      eventContext: eventContext,
      authorUserId: authorUserId,
      title: title,
      subtitle: eventContext.head.subtitle,
      location: location,
      parentId: seasonPostId,
    );
  }

  static PostTag? _tag(List<PostTag> tags, String id) {
    for (final tag in tags) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  static PostTemplate? _template(List<PostTemplate> templates, String id) {
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }
}
