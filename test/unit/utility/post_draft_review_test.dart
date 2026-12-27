import 'package:ctrim_app/models/event/event_attendance.dart';
import 'package:ctrim_app/models/post_tag.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/event_context.dart';
import 'package:ctrim_app/utility/post_draft_review.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  PostDraftReview reviewFor({
    required EventContext eventContext,
    required String title,
    required String subtitle,
    List<PostTag> allTags = const [],
  }) {
    return buildPostDraftReview(
      eventContext: eventContext,
      title: title,
      subtitle: subtitle,
      allTags: allTags,
      l10n: l10n,
    );
  }

  group('buildPostDraftReview', () {
    test('flags common missing fields on a minimal draft', () {
      final context = EventContext.adding(currentUserID: 'author-1');

      final review = reviewFor(
        eventContext: context,
        title: 'Sunday Service',
        subtitle: 'Join us this week',
      );

      expect(review.suggestionCount, greaterThan(0));
      expect(
        review.items
            .where((item) => item.status == PostDraftReviewStatus.suggestion)
            .map((e) => e.kind),
        containsAll([
          PostDraftReviewKind.eventDate,
          PostDraftReviewKind.scheduleRoles,
          PostDraftReviewKind.coverImage,
          PostDraftReviewKind.leadSpeaker,
          PostDraftReviewKind.postTags,
          PostDraftReviewKind.cellGroups,
          PostDraftReviewKind.expectedAttendees,
          PostDraftReviewKind.contributors,
          PostDraftReviewKind.mediaGallery,
        ]),
      );
      expect(review.sheetSubtitle, contains('optional'));
    });

    test('shows ready summary for title, subtitle, and location', () {
      final context = EventContext.adding(currentUserID: 'author-1');

      final review = reviewFor(
        eventContext: context,
        title: 'Youth Night',
        subtitle: 'Games and worship',
      );

      final titleItem = review.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.title);
      final subtitleItem = review.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.subtitle);
      final locationItem = review.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.location);

      expect(titleItem.status, PostDraftReviewStatus.ready);
      expect(titleItem.subtitle, 'Youth Night');
      expect(subtitleItem.status, PostDraftReviewStatus.ready);
      expect(locationItem.status, PostDraftReviewStatus.ready);
      expect(locationItem.subtitle, 'Belfast');
      expect(locationItem.tab, PostDraftReviewTab.header);
    });

    test('jumps date and location review rows to Header', () {
      final context = EventContext.adding(currentUserID: 'author-1');

      final undated = reviewFor(
        eventContext: context,
        title: 'Youth Night',
        subtitle: 'Games and worship',
      );
      final missingDate = undated.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.eventDate);
      expect(missingDate.tab, PostDraftReviewTab.header);
      expect(
        undated.items
            .firstWhere((item) => item.kind == PostDraftReviewKind.location)
            .tab,
        PostDraftReviewTab.header,
      );

      context.head.setEventDate(DateTime.now().add(const Duration(days: 7)));
      final dated = reviewFor(
        eventContext: context,
        title: 'Youth Night',
        subtitle: 'Games and worship',
      );
      expect(
        dated.items
            .firstWhere((item) => item.kind == PostDraftReviewKind.eventDate)
            .tab,
        PostDraftReviewTab.header,
      );
      expect(
        dated.items
            .firstWhere(
                (item) => item.kind == PostDraftReviewKind.scheduleRoles)
            .tab,
        PostDraftReviewTab.schedule,
      );
    });

    test('broadcast on with audience is informational', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.setNotifyBroadcast(true);
      context.syncNotificationTopics(includeLocationUmbrella: true);

      final review = reviewFor(
        eventContext: context,
        title: 'Youth Night',
        subtitle: 'This Friday',
      );

      final broadcast = review.items.firstWhere(
          (item) => item.kind == PostDraftReviewKind.broadcastNotify);
      expect(broadcast.status, PostDraftReviewStatus.info);
      expect(broadcast.subtitle, contains('Will notify'));
      expect(broadcast.subtitle, contains('Belfast'));
    });

    test('broadcast on without audience is a suggestion', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.setNotifyBroadcast(true);

      final review = reviewFor(
        eventContext: context,
        title: 'Update',
        subtitle: 'Read this',
      );

      final broadcast = review.items.firstWhere(
          (item) => item.kind == PostDraftReviewKind.broadcastNotify);
      expect(broadcast.status, PostDraftReviewStatus.suggestion);
      expect(broadcast.subtitle, contains('no audience'));
    });

    test('scheduled notify on without assignees is a suggestion', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.setNotifyScheduledMembers(true);
      context.program.addRole(
        uids: const [],
        title: 'Worship',
        detail: '',
        start: DateTime(2026, 8, 24, 10),
        end: DateTime(2026, 8, 24, 10, 30),
        forGuests: true,
        id: 1,
      );

      final review = reviewFor(
        eventContext: context,
        title: 'Service',
        subtitle: 'Sunday',
      );

      final scheduled = review.items.firstWhere(
          (item) => item.kind == PostDraftReviewKind.scheduledNotify);
      expect(scheduled.status, PostDraftReviewStatus.suggestion);
    });

    test('fully filled draft reduces suggestion count', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      final eventDate = DateTime.now().add(const Duration(days: 7));
      context.head.setEventDate(eventDate);
      context.applyTagIDs(['tag-1']);
      context.applyCellGroupIDs(['cg-1']);
      context.head
          .setLeadSpeaker(uid: 'speaker-1', name: 'Alex', imgSrc: 'img');
      context.head.addMediaItem(type: 'img', src: 'cover.jpg', title: 'Cover');
      context.applyContributorUIDs(['editor-1']);
      context.applyExpectedAttendeeUserIDs(['member-1']);
      context.media.addMediaFile(
          {'type': 'img', 'src': 'gallery.jpg', 'title': 'Photo'});
      context.program.addRole(
        uids: const ['user-a'],
        title: 'Welcome',
        detail: '',
        start: eventDate,
        end: eventDate.add(const Duration(minutes: 15)),
        forGuests: true,
        id: 2,
      );

      final review = reviewFor(
        eventContext: context,
        title: 'Service',
        subtitle: 'All welcome',
        allTags: [PostTag(id: 'tag-1', name: 'Sunday')],
      );

      expect(review.suggestionCount, 0);
      expect(review.sheetSubtitle, contains('look good'));
    });

    test('groups items by status', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.setNotifyBroadcast(true);
      context.syncNotificationTopics(includeLocationUmbrella: true);

      final review = reviewFor(
        eventContext: context,
        title: 'Sunday Service',
        subtitle: 'Join us this week',
      );

      expect(
        review.suggestionItems
            .every((item) => item.status == PostDraftReviewStatus.suggestion),
        isTrue,
      );
      expect(
        review.infoItems
            .every((item) => item.status == PostDraftReviewStatus.info),
        isTrue,
      );
      expect(
        review.readyItems
            .every((item) => item.status == PostDraftReviewStatus.ready),
        isTrue,
      );
      expect(review.suggestionItems, isNotEmpty);
      expect(review.infoItems, isNotEmpty);
      expect(review.readyItems, isNotEmpty);
      expect(
        review.suggestionItems.length +
            review.infoItems.length +
            review.readyItems.length,
        review.items.length,
      );
    });

    test('past-dated draft suggests who attended until people are selected',
        () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.head.setEventDate(DateTime(2020, 1, 1, 19));

      final empty = reviewFor(
        eventContext: context,
        title: 'Cell group',
        subtitle: 'January',
      );
      expect(
        empty.items
            .any((item) => item.kind == PostDraftReviewKind.expectedAttendees),
        isFalse,
      );
      final missing = empty.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.attended);
      expect(missing.status, PostDraftReviewStatus.suggestion);
      expect(missing.subtitle, 'None selected');

      context.applyDraftAttendees([
        AttendeeEntry.user(
          userId: 'u-1',
          displayName: 'One',
          addedBy: 'author-1',
        ),
      ]);
      final filled = reviewFor(
        eventContext: context,
        title: 'Cell group',
        subtitle: 'January',
      );
      final attended = filled.items
          .firstWhere((item) => item.kind == PostDraftReviewKind.attended);
      expect(attended.status, PostDraftReviewStatus.ready);
      expect(attended.subtitle, '1 attended');
    });

    test('upcoming drafts omit who attended and keep expected attendees', () {
      final context = EventContext.adding(currentUserID: 'author-1');
      context.head.setEventDate(DateTime.now().add(const Duration(days: 7)));

      final review = reviewFor(
        eventContext: context,
        title: 'Sunday',
        subtitle: 'Next week',
      );

      expect(
        review.items.any((item) => item.kind == PostDraftReviewKind.attended),
        isFalse,
      );
      expect(
        review.items
            .any((item) => item.kind == PostDraftReviewKind.expectedAttendees),
        isTrue,
      );
    });
  });
}
