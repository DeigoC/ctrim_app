import '../models/event/event_head.dart';
import '../models/event/event_program.dart';
import '../models/event/lead_speaker.dart';
import '../models/post_tag.dart';
import '../src/localization/app_localizations.dart';
import 'notifications/broadcast_audience.dart';
import 'event_context.dart';
import 'notifications/event_notification_copy.dart';

enum PostDraftReviewStatus { ready, suggestion, info }

/// Tab index on [AddEventPage]: Header, Info, Schedule, Media.
enum PostDraftReviewTab { header, info, schedule, media }

enum PostDraftReviewKind {
  title,
  subtitle,
  location,
  eventDate,
  scheduleRoles,
  coverImage,
  leadSpeaker,
  postTags,
  cellGroups,
  expectedAttendees,
  attended,
  contributors,
  mediaGallery,
  broadcastNotify,
  scheduledNotify,
}

class PostDraftReviewItem {
  const PostDraftReviewItem({
    required this.kind,
    required this.status,
    required this.title,
    this.subtitle,
    this.tab,
  });

  final PostDraftReviewKind kind;
  final PostDraftReviewStatus status;
  final String title;
  final String? subtitle;

  /// When set, tapping the row can jump to this tab on the add-post screen.
  final PostDraftReviewTab? tab;

  bool get isTappable => tab != null;
}

class PostDraftReview {
  const PostDraftReview({required this.items, required this.sheetSubtitle});

  final List<PostDraftReviewItem> items;
  final String sheetSubtitle;

  int get suggestionCount => items
      .where((item) => item.status == PostDraftReviewStatus.suggestion)
      .length;

  List<PostDraftReviewItem> get suggestionItems => items
      .where((item) => item.status == PostDraftReviewStatus.suggestion)
      .toList(growable: false);

  List<PostDraftReviewItem> get infoItems => items
      .where((item) => item.status == PostDraftReviewStatus.info)
      .toList(growable: false);

  List<PostDraftReviewItem> get readyItems => items
      .where((item) => item.status == PostDraftReviewStatus.ready)
      .toList(growable: false);
}

/// Builds an advisory checklist for the add-post save confirmation sheet.
PostDraftReview buildPostDraftReview({
  required EventContext eventContext,
  required String title,
  required String subtitle,
  required List<PostTag> allTags,
  required AppLocalizations l10n,
}) {
  final head = eventContext.head;
  final program = eventContext.program;
  final location = head.location;
  final topics = eventContext.metadata.topics;
  final includeUmbrella = BroadcastAudience.includesLocationUmbrella(
    topics: topics,
    locationName: location,
  );
  final broadcastAudience = BroadcastAudience.resolveFromPost(
    location: location,
    includeLocationUmbrella: includeUmbrella,
  );

  final items = <PostDraftReviewItem>[
    PostDraftReviewItem(
      kind: PostDraftReviewKind.title,
      status: PostDraftReviewStatus.ready,
      title: l10n.postSaveReviewTitleRow,
      subtitle: title,
      tab: PostDraftReviewTab.header,
    ),
    PostDraftReviewItem(
      kind: PostDraftReviewKind.subtitle,
      status: PostDraftReviewStatus.ready,
      title: l10n.postSaveReviewSubtitleRow,
      subtitle: subtitle,
      tab: PostDraftReviewTab.header,
    ),
    PostDraftReviewItem(
      kind: PostDraftReviewKind.location,
      status: PostDraftReviewStatus.ready,
      title: l10n.postSaveReviewLocation,
      subtitle: location,
      tab: PostDraftReviewTab.header,
    ),
    _eventDateItem(head.eventDate, program, l10n),
    _scheduleRolesItem(program, l10n),
    _coverImageItem(head.getKeyGraphic(), l10n),
    _leadSpeakerItem(head, l10n),
    _postTagsItem(head.tagIDs.length, l10n),
    _cellGroupsItem(head.cellGroupIDs.length, l10n),
    if (head.isRecent)
      _attendedItem(eventContext.draftAttendees.length, l10n)
    else
      _expectedAttendeesItem(eventContext.expectedAttendeeUserIDs.length, l10n),
    _contributorsItem(eventContext.metadata.contributorUIDs.length, l10n),
    _mediaGalleryItem(eventContext.media.allMedia.length, l10n),
    _broadcastNotifyItem(
      notifyBroadcast: eventContext.notifyBroadcast,
      audience: broadcastAudience,
      l10n: l10n,
    ),
    _scheduledNotifyItem(
      notifyScheduledMembers: eventContext.notifyScheduledMembers,
      program: program,
      l10n: l10n,
    ),
  ];

  final suggestionCount = items
      .where((item) => item.status == PostDraftReviewStatus.suggestion)
      .length;
  return PostDraftReview(
    items: items,
    sheetSubtitle: suggestionCount == 0
        ? l10n.postSaveReviewAllGood
        : l10n.postSaveReviewOptionalCount(suggestionCount),
  );
}

PostDraftReviewItem _eventDateItem(
  DateTime? eventDate,
  EventProgram program,
  AppLocalizations l10n,
) {
  if (eventDate == null) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.eventDate,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewEventDate,
      subtitle: l10n.postSaveReviewNoDate,
      tab: PostDraftReviewTab.header,
    );
  }

  String subtitle;
  if (program.allDay) {
    subtitle = l10n.postSaveReviewAllDayWhen(
      EventNotificationCopy.formatEventDate(eventDate),
    );
  } else if (program.finishTime != null) {
    subtitle =
        '${EventNotificationCopy.formatEventDateTime(eventDate)} – ${EventNotificationCopy.formatEventTime(program.finishTime!)}';
  } else {
    subtitle = EventNotificationCopy.formatEventDateTime(eventDate);
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.eventDate,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewEventDate,
    subtitle: subtitle,
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _scheduleRolesItem(
  EventProgram program,
  AppLocalizations l10n,
) {
  final roleCount = program.roles.length;
  if (roleCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.scheduleRoles,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewSchedule,
      subtitle: l10n.postSaveReviewNoRoles,
      tab: PostDraftReviewTab.schedule,
    );
  }

  final assignedCount = program.roles.where((role) {
    final uids = role['uids'];
    return uids is List && uids.isNotEmpty;
  }).length;

  if (assignedCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.scheduleRoles,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewSchedule,
      subtitle: l10n.postSaveReviewRolesUnassigned(roleCount),
      tab: PostDraftReviewTab.schedule,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.scheduleRoles,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewSchedule,
    subtitle: l10n.postSaveReviewRolesAssigned(roleCount, assignedCount),
    tab: PostDraftReviewTab.schedule,
  );
}

PostDraftReviewItem _coverImageItem(String? keyGraphic, AppLocalizations l10n) {
  if (keyGraphic == null || keyGraphic.isEmpty) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.coverImage,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewCover,
      subtitle: l10n.postSaveReviewNoCover,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.coverImage,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewCover,
    subtitle: l10n.postSaveReviewCoverSet,
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _leadSpeakerItem(EventHead head, AppLocalizations l10n) {
  if (!head.hasLeadSpeaker) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.leadSpeaker,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewSpeakers,
      subtitle: l10n.postSaveReviewNotSet,
      tab: PostDraftReviewTab.header,
    );
  }

  final joined = LeadSpeakerSnapshot.joinNames(
    head.leadSpeakers.map((speaker) => speaker.name),
  );
  return PostDraftReviewItem(
    kind: PostDraftReviewKind.leadSpeaker,
    status: PostDraftReviewStatus.ready,
    title: head.leadSpeakers.length > 1
        ? l10n.postSaveReviewSpeakers
        : l10n.postSaveReviewLeadSpeaker,
    subtitle: joined ?? l10n.postSaveReviewSet,
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _postTagsItem(int tagCount, AppLocalizations l10n) {
  if (tagCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.postTags,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewPostTags,
      subtitle: l10n.postSaveReviewNoneSelected,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.postTags,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewPostTags,
    subtitle: l10n.postSaveReviewCountSelected(tagCount),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _cellGroupsItem(int groupCount, AppLocalizations l10n) {
  if (groupCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.cellGroups,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewCellGroups,
      subtitle: l10n.postSaveReviewNoneLinked,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.cellGroups,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewCellGroups,
    subtitle: l10n.postSaveReviewCountLinked(groupCount),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _attendedItem(int attendedCount, AppLocalizations l10n) {
  if (attendedCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.attended,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewWhoAttended,
      subtitle: l10n.postSaveReviewNoneSelected,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.attended,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewWhoAttended,
    subtitle: l10n.postSaveReviewAttendedCount(attendedCount),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _expectedAttendeesItem(
  int expectedCount,
  AppLocalizations l10n,
) {
  if (expectedCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.expectedAttendees,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewExpected,
      subtitle: l10n.postSaveReviewNoneSet,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.expectedAttendees,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewExpected,
    subtitle: l10n.postSaveReviewExpectedCount(expectedCount),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _contributorsItem(
  int contributorCount,
  AppLocalizations l10n,
) {
  if (contributorCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.contributors,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewContributors,
      subtitle: l10n.postSaveReviewOnlyYou,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.contributors,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewContributors,
    subtitle: l10n.postSaveReviewContributorCount(contributorCount),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _mediaGalleryItem(int mediaCount, AppLocalizations l10n) {
  if (mediaCount == 0) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.mediaGallery,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewMedia,
      subtitle: l10n.postSaveReviewNoMedia,
      tab: PostDraftReviewTab.media,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.mediaGallery,
    status: PostDraftReviewStatus.ready,
    title: l10n.postSaveReviewMedia,
    subtitle: l10n.postSaveReviewMediaCount(mediaCount),
    tab: PostDraftReviewTab.media,
  );
}

PostDraftReviewItem _broadcastNotifyItem({
  required bool notifyBroadcast,
  required List<String> audience,
  required AppLocalizations l10n,
}) {
  if (!notifyBroadcast) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.broadcastNotify,
      status: PostDraftReviewStatus.ready,
      title: l10n.postSaveReviewBroadcast,
      subtitle: l10n.postSaveReviewBroadcastOff,
      tab: PostDraftReviewTab.header,
    );
  }

  if (audience.isEmpty) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.broadcastNotify,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewBroadcast,
      subtitle: l10n.postSaveReviewBroadcastNoAudience,
      tab: PostDraftReviewTab.header,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.broadcastNotify,
    status: PostDraftReviewStatus.info,
    title: l10n.postSaveReviewBroadcast,
    subtitle:
        l10n.postSaveReviewWillNotify(BroadcastAudience.describe(audience)),
    tab: PostDraftReviewTab.header,
  );
}

PostDraftReviewItem _scheduledNotifyItem({
  required bool notifyScheduledMembers,
  required EventProgram program,
  required AppLocalizations l10n,
}) {
  if (!notifyScheduledMembers) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.scheduledNotify,
      status: PostDraftReviewStatus.ready,
      title: l10n.postSaveReviewScheduled,
      subtitle: l10n.postSaveReviewOff,
      tab: PostDraftReviewTab.header,
    );
  }

  final hasAssignees = program.roles.any((role) {
    final uids = role['uids'];
    return uids is List && uids.isNotEmpty;
  });

  if (!hasAssignees) {
    return PostDraftReviewItem(
      kind: PostDraftReviewKind.scheduledNotify,
      status: PostDraftReviewStatus.suggestion,
      title: l10n.postSaveReviewScheduled,
      subtitle: l10n.postSaveReviewScheduledNoAssignees,
      tab: PostDraftReviewTab.schedule,
    );
  }

  return PostDraftReviewItem(
    kind: PostDraftReviewKind.scheduledNotify,
    status: PostDraftReviewStatus.info,
    title: l10n.postSaveReviewScheduled,
    subtitle: l10n.postSaveReviewScheduledWillNotify,
    tab: PostDraftReviewTab.schedule,
  );
}
