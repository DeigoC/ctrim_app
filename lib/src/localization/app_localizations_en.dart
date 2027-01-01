// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CTRIM App';

  @override
  String get startupTitle => 'CTRIM';

  @override
  String get startupPleaseWait => 'Please wait…';

  @override
  String get startupStarting => 'Starting CTRIM…';

  @override
  String get startupPreparing => 'Getting the app ready…';

  @override
  String get startupOpening => 'Opening CTRIM…';

  @override
  String get startupCatalogs => 'Loading churches and groups…';

  @override
  String get startupPosts => 'Loading the bulletin…';

  @override
  String get startupPeople => 'Loading people…';

  @override
  String get startupSigningIn => 'Signing in…';

  @override
  String get startupSnippetPlaceholderVerseOne =>
      'The Lord is my shepherd; I shall not want.';

  @override
  String get startupSnippetPlaceholderVerseOneAttribution => 'Psalm 23:1';

  @override
  String get startupSnippetPlaceholderQuoteOne =>
      'Thou hast made us for thyself, O Lord, and our heart is restless until it rests in thee.';

  @override
  String get startupSnippetPlaceholderQuoteOneAttribution =>
      'Augustine of Hippo';

  @override
  String get startupSnippetPlaceholderVerseTwo =>
      'Come unto me, all ye that labour and are heavy laden, and I will give you rest.';

  @override
  String get startupSnippetPlaceholderVerseTwoAttribution => 'Matthew 11:28';

  @override
  String get startupSnippetPlaceholderQuoteTwo =>
      'Faith is to believe what you do not see; the reward of this faith is to see what you believe.';

  @override
  String get startupSnippetPlaceholderQuoteTwoAttribution =>
      'Augustine of Hippo';

  @override
  String get volunteersTitle => 'People';

  @override
  String volunteersTitleLocation(String location) {
    return '$location People';
  }

  @override
  String get volunteersFilterAll => 'All';

  @override
  String get volunteersFilterServing => 'Serving';

  @override
  String get volunteersFilterEveryone => 'Everyone';

  @override
  String get volunteersSearchHint => 'Search people...';

  @override
  String get volunteersEmpty => 'No people found';

  @override
  String volunteersEmptySearch(String query) {
    return 'No people match \"$query\"';
  }

  @override
  String volunteersSearchWithoutFiltersBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return 'No matches with current filters. Showing $_temp0 who match without filters (other locations, everyone, and placeholders you can see).';
  }

  @override
  String get volunteersWidenSearch => 'Widen search';

  @override
  String volunteersEmptyLocation(String location) {
    return 'No people in $location';
  }

  @override
  String get volunteersEmptyServing =>
      'No serving people here. Turn off Serving to see everyone.';

  @override
  String volunteersEmptyServingLocation(String location) {
    return 'No serving people in $location. Turn off Serving to see everyone.';
  }

  @override
  String get registerUser => 'Register person';

  @override
  String get volunteersMenuTitle => 'Who\'s Who';

  @override
  String get volunteersMenuSubtitle => 'Leaders, ministries, and members';

  @override
  String get peopleAndTeamsSectionTitle => 'People & Teams';

  @override
  String get personalForYouSectionTitle => 'For You';

  @override
  String get personalSurveysSectionTitle => 'Surveys';

  @override
  String get personalSettingsPageTitle => 'Settings';

  @override
  String get personalSettingsEntrySubtitle =>
      'Appearance, notifications, share, and account';

  @override
  String get personalSettingsEntryGuestSubtitle =>
      'Appearance, share, Slide Deck, and legal';

  @override
  String get personalSettingsProfilePictureTitle => 'Profile Picture';

  @override
  String get personalSettingsProfilePictureSubtitle => 'Update your photo URL';

  @override
  String get personalSettingsShareTitle => 'Share Web App';

  @override
  String get personalSettingsShareSubtitle =>
      'Share link or add to home screen';

  @override
  String get personalProductGuideTitle => 'Product Guide';

  @override
  String get personalProductGuideGuestSubtitle =>
      'How the app works — open to everyone';

  @override
  String get personalProductGuideSignedInSubtitle =>
      'A short start if you serve or lead';

  @override
  String get personalSignInTitle => 'Sign In or Create Account';

  @override
  String get personalSignInSubtitle => 'Access your account or register';

  @override
  String get personalMyPostsSubtitle => 'View your created posts';

  @override
  String get mySchedule => 'My Schedule';

  @override
  String get myScheduleSubtitle => 'View your tasks and roles';

  @override
  String get personalScheduleEmpty => 'No upcoming tasks assigned for now.';

  @override
  String get personalScheduleViewFull => 'View Full Schedule';

  @override
  String personalScheduleViewAll(int count) {
    return 'View All $count Upcoming';
  }

  @override
  String get personalMinistryScheduleView => 'View ministry schedule';

  @override
  String get personalMinistryScheduleEmpty => 'No ministry slots coming up.';

  @override
  String get personalMinistryScheduleCovered => 'Covered';

  @override
  String get personalMinistryScheduleQuiet => 'Nothing soon';

  @override
  String get personalMinistryScheduleRetry => 'Try again';

  @override
  String get personalCellGroupsTitle => 'Cell Groups';

  @override
  String get personalCellGroupsSubtitle => 'Your groups and upcoming meetings';

  @override
  String get personalCellGroupsEmpty =>
      'You are not in a cell group yet. Browse groups to find one that fits you.';

  @override
  String get personalCellGroupsBrowse => 'Browse Cell Groups';

  @override
  String get personalCellGroupsNoUpcoming =>
      'No upcoming meetings in the next 8 weeks.';

  @override
  String personalCellGroupLedBy(String leader) {
    return 'Led by $leader';
  }

  @override
  String get personalCellGroupLeaderTbc => 'Leader TBC';

  @override
  String personalCellGroupsMoreMeetings(int count) {
    return 'And $count more upcoming meetings';
  }

  @override
  String get personalScheduleDateTbc => 'Date TBC';

  @override
  String personalScheduleRolesCount(int count) {
    return '$count roles';
  }

  @override
  String get personalScheduleUntitledEvent => 'Untitled event';

  @override
  String get teamRota => 'Ministry Schedule';

  @override
  String get teamRotaSubtitle => 'What your ministries are down for';

  @override
  String teamRotaHorizon(int months) {
    return 'Next $months months';
  }

  @override
  String get teamRotaLoadingHeads => 'Loading upcoming posts…';

  @override
  String get teamRotaLoadingProgrammes => 'Loading programmes…';

  @override
  String get teamRotaCouldNotLoad => 'Could not load ministry schedule';

  @override
  String get teamRotaEmptyTitle => 'No ministry slots in this window';

  @override
  String get teamRotaEmptyBody =>
      'Programme roles for the selected ministries will show here, including slots that still need people. Clear the ministry filters to see every tagged slot. Tap a slot to see who is on it.';

  @override
  String get teamRotaUnassigned => 'Unassigned';

  @override
  String get teamRotaFilterLocation => 'Location';

  @override
  String get teamRotaFilterTeams => 'Ministry';

  @override
  String get teamRotaFilterTooltip => 'Filter';

  @override
  String get teamRotaFilterSheetTitle => 'Filter schedule';

  @override
  String get teamRotaFilterSheetSubtitle => 'Location and open slots';

  @override
  String get refineMoreFilters => 'More filters';

  @override
  String get teamRotaClearMinistries => 'Clear ministries';

  @override
  String get teamRotaChangeFilter => 'Change filter';

  @override
  String get teamRotaOpenPost => 'Open post';

  @override
  String get teamRotaNoOneAssigned => 'No one assigned';

  @override
  String get teamRotaFilterShow => 'Show';

  @override
  String get teamRotaNeedsPeople => 'Needs people';

  @override
  String get teamRotaNeedsPeopleSubtitle =>
      'Only slots that still need someone';

  @override
  String get teamRotaSharedResponsibilities => 'Shared responsibilities';

  @override
  String get teamRotaSharedResponsibilitiesSubtitle =>
      'Ministry slots that do not need a named person';

  @override
  String get teamRotaSharedResponsibility => 'Shared responsibility';

  @override
  String get scheduleNeedsNamedPerson => 'Needs a named person';

  @override
  String get scheduleNeedsNamedPersonHint =>
      'Turn off when Ministry Schedule should not ask anyone to fill this slot';

  @override
  String get teamRotaYou => 'You';

  @override
  String teamRotaCardGaps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need people',
      one: '1 needs people',
    );
    return '$_temp0';
  }

  @override
  String get teamRotaYoureServing => 'You\'re serving';

  @override
  String teamRotaYoureOnOne(String role) {
    return 'You\'re on $role';
  }

  @override
  String teamRotaYoureOnTwo(String first, String second) {
    return 'You\'re on $first and $second';
  }

  @override
  String teamRotaYoureOnThree(String first, String second, String third) {
    return 'You\'re on $first, $second, and $third';
  }

  @override
  String teamRotaYoureOnMore(String first, String second, int extra) {
    return 'You\'re on $first, $second, and $extra more';
  }

  @override
  String get teamRotaOnDuty => 'On duty';

  @override
  String get teamRotaRunningOrder => 'Running order';

  @override
  String teamRotaSameAs(String title) {
    return 'Same as $title';
  }

  @override
  String teamRotaPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get teamRotaGapsCovered => 'Every slot in this view has someone';

  @override
  String get teamRotaMine => 'Mine';

  @override
  String get teamRotaAll => 'All';

  @override
  String get teamRotaClaim => 'I\'ll do this';

  @override
  String get teamRotaRelease => 'Take me off';

  @override
  String get teamRotaAssignPeople => 'Assign people';

  @override
  String get teamRotaSharedSlotTitle => 'This slot is shared';

  @override
  String teamRotaSharedSlotBody(String ministries) {
    return 'This slot is tagged for $ministries. Saving updates the people for every ministry on it.';
  }

  @override
  String get teamRotaSharedSlotBodyGeneric =>
      'This slot belongs to more than one ministry. Saving updates the people for every ministry on it.';

  @override
  String get teamRotaSavingAssignees => 'Saving lineup';

  @override
  String get teamRotaCouldNotSave => 'Could not save the lineup';

  @override
  String get teamRotaRoleMissing => 'That slot is no longer on the post.';

  @override
  String teamRotaMinistryHeads(String ministry) {
    return '$ministry heads';
  }

  @override
  String get userProfileLeaderBadge => 'Leader';

  @override
  String get userProfileAdminBadge => 'Admin';

  @override
  String get userProfileCellGroupLeaderBadge => 'CG Leader';

  @override
  String get userProfileCellGroups => 'Cell groups';

  @override
  String get userProfileNoCellGroups => 'Not in a cell group.';

  @override
  String get userProfileCellGroupAttendedRecent =>
      'Attended in the past 3 weeks';

  @override
  String userProfileCellGroupMeetingsAttendedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Attended $count cell group meetings in the past 3 weeks',
      one: 'Attended 1 cell group meeting in the past 3 weeks',
    );
    return '$_temp0';
  }

  @override
  String userProfileCellGroupMeetingsHostedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hosted $count cell group meetings in the past 3 weeks',
      one: 'Hosted 1 cell group meeting in the past 3 weeks',
    );
    return '$_temp0';
  }

  @override
  String userProfileCellGroupMeetingsParticipatedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Took part in $count cell group meetings in the past 3 weeks',
      one: 'Took part in 1 cell group meeting in the past 3 weeks',
    );
    return '$_temp0';
  }

  @override
  String userProfileCellGroupGroupsAttendedSuffix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return 'across $_temp0';
  }

  @override
  String get userProfileCellGroupNoAttendanceRecent =>
      'No cell group attendance in the past 3 weeks';

  @override
  String get userProfileCellGroupRecentMeetings => 'Recent meetings';

  @override
  String userProfileCellGroupRecentMeetingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meetings',
      one: '1 meeting',
    );
    return '$_temp0';
  }

  @override
  String get userProfileCellGroupMeetingAttended => 'Attended';

  @override
  String get userProfileCellGroupMeetingHosted => 'Hosted';

  @override
  String get userProfileCellGroupMeetingMissed => 'Not checked in';

  @override
  String get userProfileDevotionals => 'Devotionals';

  @override
  String userProfileDevotionalsSubmittedCount(int submitted, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      submitted,
      locale: localeName,
      other: 'Submitted $submitted of $total journal days this week',
      one: 'Submitted 1 of $total journal days this week',
    );
    return '$_temp0';
  }

  @override
  String get userProfileDevotionalsNoneSubmitted =>
      'No journal days submitted this week';

  @override
  String get userProfileDevotionalsNotSubmitted => 'Not submitted';

  @override
  String get userProfileCellGroupNoRecentMeetings =>
      'No linked cell group meetings in the past 3 weeks';

  @override
  String get userProfileUpcomingTasks => 'Upcoming tasks';

  @override
  String get userProfileNoUpcomingTasks => 'No upcoming tasks assigned.';

  @override
  String get userProfileViewFullSchedule => 'View full schedule';

  @override
  String get userProfileViewPosts => 'View posts';

  @override
  String get userProfileContributorPosts => 'Recent contributor posts';

  @override
  String get userProfileNoContributorPosts =>
      'Not a contributor on any posts yet.';

  @override
  String get userProfileEditUser => 'Edit user';

  @override
  String get userProfileUntitledEvent => 'Untitled event';

  @override
  String get userProfileRecentActivity => 'Recent activity';

  @override
  String get userProfileNoRecentActivity => 'No recent activity';

  @override
  String get userProfileViewAllActivity => 'View all activity';

  @override
  String get userActivityPageTitle => 'Activity';

  @override
  String get userActivityDenied =>
      'Only area admins can view the full activity log.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get userTagsFilterClear => 'Clear';

  @override
  String get userTagsAssignLabel => 'Ministry';

  @override
  String get userTagsScheduleHint =>
      'Ministries for this slot — separate from who is assigned.';

  @override
  String get userTagsNoneAvailable =>
      'No ministries yet. Area admins can add them from View Ministries.';

  @override
  String get userTagsNoneSelected => 'No ministries selected';

  @override
  String get userTagsManage => 'Manage ministries';

  @override
  String get userTagsSelectTitle => 'Select ministries';

  @override
  String get userTagsSearchHint => 'Search ministries';

  @override
  String get manageSpeakers => 'Manage speakers';

  @override
  String get selectSpeakers => 'Select speakers';

  @override
  String get speakersFieldHint =>
      'Up to 3. First person is the cover when the post has no photo.';

  @override
  String get titleDetailsMoreOptions => 'More options';

  @override
  String get editDateMoreOptions => 'More options';

  @override
  String get editDateClearStart => 'Clear date';

  @override
  String get editDateMapLinkOptional => 'Map link (optional)';

  @override
  String get editDateLocationHelp =>
      'Paste a street address or meeting link. A map link helps people find the place.';

  @override
  String get manageUserTagsTitle => 'Ministry';

  @override
  String get manageUserTagsAdd => 'Add ministry';

  @override
  String get manageUserTagsEmpty =>
      'No ministries yet. Add ministries like Worship, Technical, or Usher.';

  @override
  String get manageUserTagsSeedDefaults => 'Add starter ministries';

  @override
  String get manageUserTagsActive => 'Active';

  @override
  String get manageUserTagsInactive => 'Inactive';

  @override
  String get manageUserTagsMoveUp => 'Move up';

  @override
  String get manageUserTagsMoveDown => 'Move down';

  @override
  String get manageUserTagsEdit => 'Edit';

  @override
  String get manageUserTagsDeactivate => 'Deactivate';

  @override
  String get manageUserTagsActivate => 'Activate';

  @override
  String get manageUserTagsDelete => 'Delete';

  @override
  String get manageUserTagsNameLabel => 'Name';

  @override
  String get manageUserTagsColorLabel => 'Color (optional)';

  @override
  String get catalogColorNone => 'None';

  @override
  String get catalogColorHue => 'Hue';

  @override
  String get catalogColorShade => 'Shade';

  @override
  String get manageUserTagsCreate => 'Create';

  @override
  String manageUserTagsDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String manageUserTagsDeleteBlocked(int count) {
    return 'Cannot delete — $count people are still in this ministry. Deactivate it instead.';
  }

  @override
  String get manageUserTagsMenuTitle => 'View Ministries';

  @override
  String get manageUserTagsMenuSubtitle => 'Create and edit ministries';

  @override
  String get manageUserTagsVisibleToGuests => 'Visible to guests';

  @override
  String get manageUserTagsVisibleToGuestsSubtitle =>
      'Turn off to hide this label from guests on profiles, schedule details, and View Ministries. People and schedule lines still show.';

  @override
  String get manageUserTagsHiddenFromGuests => 'Hidden from guests';

  @override
  String get manageUserTagsDescriptionLabel => 'Description';

  @override
  String get manageUserTagsImageUrlLabel => 'Image URL';

  @override
  String get manageUserTagsImageUrlHint => 'https://…';

  @override
  String get manageUserTagsDescriptionHint => 'What this ministry does';

  @override
  String get manageUserTagsDescriptionMissing => 'No description yet';

  @override
  String get userTagsBrowseSubtitle => 'What each ministry is for';

  @override
  String get userTagsBrowseEmpty => 'No ministries to show yet.';

  @override
  String get userTagsLoading => 'Loading ministries…';

  @override
  String get userTagsDetailEmpty =>
      'More about this ministry will be added here.';

  @override
  String get userTagsUnavailable => 'This ministry is no longer available.';

  @override
  String get userTagDetailLocation => 'Location';

  @override
  String get userTagDetailNoLocations =>
      'Church locations are not set up yet, so heads, members, and photos cannot be shown by site.';

  @override
  String get userTagDetailHeads => 'Heads';

  @override
  String userTagDetailHeadsSubtitle(String location) {
    return 'Who leads this ministry at $location';
  }

  @override
  String userTagDetailHeadsEmpty(String location) {
    return 'No heads listed for $location yet.';
  }

  @override
  String get userTagDetailChooseHeads => 'Choose heads';

  @override
  String get userTagDetailMembers => 'Members';

  @override
  String userTagDetailMembersSubtitle(String location) {
    return 'People in this ministry at $location';
  }

  @override
  String userTagDetailMembersEmpty(String location) {
    return 'No one at $location is in this ministry yet.';
  }

  @override
  String get userTagDetailGallery => 'Photos';

  @override
  String userTagDetailGallerySubtitle(String location) {
    return 'Photos from $location';
  }

  @override
  String userTagDetailGalleryEmpty(String location) {
    return 'No photos for $location yet.';
  }

  @override
  String get userTagDetailAddPhoto => 'Add photo';

  @override
  String get userTagDetailRemovePhoto => 'Remove photo';

  @override
  String userTagDetailRemovePhotoConfirm(String location) {
    return 'Remove this photo from $location?';
  }

  @override
  String get userTagDetailPhotosImagesOnly =>
      'Ministry albums only support images.';

  @override
  String userTagDetailGalleryFull(int count) {
    return 'This location already has the maximum of $count photos.';
  }

  @override
  String get userTagDetailUpcoming => 'Upcoming';

  @override
  String userTagDetailUpcomingSubtitle(int months, String location) {
    return 'Next $months months at $location';
  }

  @override
  String get userTagDetailPast => 'Already done';

  @override
  String userTagDetailPastSubtitle(int months, String location) {
    return 'Previous $months months at $location';
  }

  @override
  String userTagDetailScheduleEmptyUpcoming(String location) {
    return 'No upcoming slots for this ministry at $location.';
  }

  @override
  String userTagDetailScheduleEmptyPast(String location) {
    return 'No past slots for this ministry at $location in this window.';
  }

  @override
  String get userTagDetailScheduleLoading => 'Loading posts…';

  @override
  String get userTagDetailScheduleLoadingProgrammes => 'Loading programmes…';

  @override
  String get userTagDetailScheduleCouldNotLoad =>
      'Could not load this ministry\'s schedule';

  @override
  String get userTagDetailCouldNotSave =>
      'Could not save this ministry. Try again.';

  @override
  String get postTagsFilterClear => 'Clear tags';

  @override
  String get postTagsAssignLabel => 'Content tags';

  @override
  String get postTagsNoneAvailable =>
      'No post tags yet. Area admins can create tags in Admin Tools.';

  @override
  String get postTagsNoneSelected => 'No tags selected';

  @override
  String get postTagsManage => 'Manage tags';

  @override
  String get postTagsSelectTitle => 'Select content tags';

  @override
  String get postTagsSearchHint => 'Search tags...';

  @override
  String get postTagsNotifiableFilter => 'Notification streams';

  @override
  String get managePostTagsTitle => 'Post Tags';

  @override
  String get managePostTagsAdd => 'Add tag';

  @override
  String get managePostTagsEmpty =>
      'No post tags yet. Add labels such as Sunday Worship or Midweek so people can filter the bulletin.';

  @override
  String get managePostTagsSeedDefaults => 'Add starter tags';

  @override
  String get managePostTagsActive => 'Active';

  @override
  String get managePostTagsInactive => 'Inactive';

  @override
  String get managePostTagsMoveUp => 'Move up';

  @override
  String get managePostTagsMoveDown => 'Move down';

  @override
  String get managePostTagsEdit => 'Edit';

  @override
  String get managePostTagsDeactivate => 'Deactivate';

  @override
  String get managePostTagsActivate => 'Activate';

  @override
  String get managePostTagsDelete => 'Delete';

  @override
  String get managePostTagsNameLabel => 'Tag name';

  @override
  String get managePostTagsColorLabel => 'Color (optional)';

  @override
  String get managePostTagsStreamKindLabel => 'Notify stream kind (optional)';

  @override
  String get managePostTagsStreamKindHelper =>
      'Combined with post location, e.g. sunday-service → belfast-sunday-service';

  @override
  String managePostTagsStreamKindHint(String kind) {
    return 'Notifies: $kind';
  }

  @override
  String get managePostTagsNoStream => 'Filter only (no notifications)';

  @override
  String get managePostTagsCreate => 'Create';

  @override
  String managePostTagsDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String managePostTagsDeleteBlocked(int count) {
    return 'Cannot delete — $count posts still have this tag. Deactivate it instead.';
  }

  @override
  String get managePostTagsMenuTitle => 'Post Tags';

  @override
  String get managePostTagsMenuSubtitle => 'Attendance and recent posts';

  @override
  String get managePostTagsDescriptionLabel => 'Description';

  @override
  String get managePostTagsDescriptionHint => 'What these posts are for';

  @override
  String get managePostTagsImageUrlLabel => 'Image URL';

  @override
  String get managePostTagsImageUrlHint => 'https://…';

  @override
  String get postTagsBrowseEmpty => 'No post tags to show yet.';

  @override
  String get postTagsSignedInOnly => 'Sign in to view post tags.';

  @override
  String get postTagsLoading => 'Loading post tags…';

  @override
  String get postTagDetailStatsTitle => 'By location';

  @override
  String get postTagDetailStatsSubtitle =>
      'Already held, and what\'s still ahead';

  @override
  String get postTagDetailDescriptionEmpty =>
      'More about this tag will be added here.';

  @override
  String get postTagDetailLocation => 'Location';

  @override
  String get postTagDetailAllLocations => 'All';

  @override
  String get postTagDetailProgressTitle => 'So far';

  @override
  String get postTagDetailProgressSubtitle => 'Past 2 months';

  @override
  String postTagDetailProgressSubtitleAt(String location) {
    return 'Past 2 months at $location';
  }

  @override
  String get postTagDetailProgressFootnote =>
      'Today and the next 3 weeks are listed under Coming up, and are not part of these totals.';

  @override
  String get postTagDetailEventsLabel => 'Events';

  @override
  String get postTagDetailEventsHint => 'Already held';

  @override
  String get postTagDetailAttendedLabel => 'Attended';

  @override
  String get postTagDetailAttendedHint => 'Total on these posts';

  @override
  String get postTagDetailAverageLabel => 'Average';

  @override
  String get postTagDetailAverageHint => 'Per event, including none recorded';

  @override
  String postTagDetailAverageShort(String value) {
    return 'avg $value';
  }

  @override
  String get postTagDetailInterestedLabel => 'Interested';

  @override
  String get postTagDetailInterestedHint => 'Total on these posts';

  @override
  String postTagDetailComingUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coming up',
      one: '1 coming up',
    );
    return '$_temp0';
  }

  @override
  String get postTagDetailTrendSubtitle => 'Weekly posts with this tag';

  @override
  String get postTagDetailTrendWeeklyHint => 'Weekly · past 2 months';

  @override
  String get postTagDetailUpcomingTitle => 'Coming up';

  @override
  String get postTagDetailUpcomingSubtitle => 'Next 3 weeks';

  @override
  String postTagDetailUpcomingSubtitleAt(String location) {
    return 'Next 3 weeks at $location';
  }

  @override
  String get postTagDetailUpcomingEmpty =>
      'Nothing dated with this tag in the next 3 weeks.';

  @override
  String get postTagDetailRecentTitle => 'Recent posts';

  @override
  String get postTagDetailRecentSubtitle => 'Past 2 months';

  @override
  String postTagDetailRecentSubtitleAt(String location) {
    return 'Past 2 months at $location';
  }

  @override
  String get postTagDetailRecentEmpty =>
      'No dated posts with this tag in the past 2 months.';

  @override
  String postTagDetailAndMore(int count) {
    return 'And $count more';
  }

  @override
  String get postTagDetailSpeakersTitle => 'Speakers';

  @override
  String get postTagDetailSpeakersSubtitle => 'From the past 2 months';

  @override
  String postTagDetailSpeakersSubtitleAt(String location) {
    return 'From the past 2 months at $location';
  }

  @override
  String postTagDetailSpeakerPosts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posts',
      one: '1 post',
    );
    return '$_temp0';
  }

  @override
  String get postTagDetailEmpty =>
      'No dated posts with this tag in this window.';

  @override
  String postTagDetailEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String postTagDetailAttendance(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attended',
      one: '1 attended',
    );
    return '$_temp0';
  }

  @override
  String get postTagDetailLoading => 'Loading tag activity…';

  @override
  String get postTagDetailLoadError => 'Could not load tag activity';

  @override
  String get postTagDetailUnavailable =>
      'This post tag is no longer available.';

  @override
  String get manageUserLocationsTitle => 'Manage Locations';

  @override
  String get manageUserLocationsAdd => 'Add location';

  @override
  String get manageUserLocationsEmpty =>
      'No locations yet. Add places like Belfast, Portadown, or North Coast.';

  @override
  String get manageUserLocationsSeedDefaults => 'Add starter locations';

  @override
  String get manageUserLocationsActive => 'Active';

  @override
  String get manageUserLocationsInactive => 'Inactive';

  @override
  String get manageUserLocationsMoveUp => 'Move up';

  @override
  String get manageUserLocationsMoveDown => 'Move down';

  @override
  String get manageUserLocationsEdit => 'Edit';

  @override
  String get manageUserLocationsDeactivate => 'Deactivate';

  @override
  String get manageUserLocationsActivate => 'Activate';

  @override
  String get manageUserLocationsDelete => 'Delete';

  @override
  String get manageUserLocationsNameLabel => 'Location name';

  @override
  String get manageUserLocationsCreate => 'Create';

  @override
  String manageUserLocationsDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String manageUserLocationsDeleteBlocked(int count) {
    return 'Cannot delete — $count people still have this location. Deactivate it instead.';
  }

  @override
  String manageUserLocationsDuplicate(String name) {
    return 'A location named \"$name\" already exists.';
  }

  @override
  String get manageUserLocationsMenuTitle => 'Locations';

  @override
  String get manageUserLocationsMenuSubtitle => 'Names and cover photos';

  @override
  String get manageUserLocationsPhotos => 'Photos';

  @override
  String get manageUserLocationsPhotosHint =>
      'Add photos for this place. The cover appears on the locations list and at the top of Who\'s Who when this location is selected.';

  @override
  String get manageUserLocationsPhotosEmpty => 'No photos yet.';

  @override
  String get manageUserLocationsAddPhoto => 'Add photo';

  @override
  String get manageUserLocationsCoverPhoto => 'Cover';

  @override
  String get manageUserLocationsSetAsCover => 'Tap to set as cover';

  @override
  String get manageUserLocationsPhotosImagesOnly =>
      'Locations only support images for now.';

  @override
  String get manageUserLocationsRemovePhoto => 'Remove photo';

  @override
  String get manageUserLocationsPhotoFallback => 'Photo';

  @override
  String get volunteersEmptyTags => 'No people match the selected ministries';

  @override
  String get selectUsersTitle => 'Select people';

  @override
  String get selectUsersFilterSheetSubtitle => 'Location and who is shown';

  @override
  String get selectUsersFilterSelected => 'Selected';

  @override
  String get selectUsersFilterSelectedHint =>
      'Only people you have already selected.';

  @override
  String get selectUsersEmptySelected => 'No people selected yet';

  @override
  String get selectUsersDone => 'Done';

  @override
  String selectUsersSelected(int count) {
    return '$count selected';
  }

  @override
  String get selectUsersAddFromCellGroup => 'Add from cell group';

  @override
  String get selectUsersAddingFromCellGroup => 'Adding from cell group…';

  @override
  String get selectUsersSelectAll => 'Select all';

  @override
  String get selectUsersUnselectAll => 'Unselect all';

  @override
  String selectUsersSelectSurname(String surname) {
    return 'Select $surname';
  }

  @override
  String selectUsersUnselectSurname(String surname) {
    return 'Unselect $surname';
  }

  @override
  String selectCatalogSelected(int count) {
    return '$count selected';
  }

  @override
  String get selectCatalogNoResults => 'No matches for your search or filters.';

  @override
  String get selectUsersManageMembers => 'Manage members';

  @override
  String get selectUsersContributorsTitle => 'Select contributors';

  @override
  String get selectUsersManageContributors => 'Manage contributors';

  @override
  String get selectUsersCreatePlaceholder => 'Create placeholder';

  @override
  String get selectUsersCreatePlaceholderTitle => 'Create placeholder';

  @override
  String get selectUsersCreatePlaceholderBody =>
      'Create a temporary profile with no login. You can link their account later after they register.';

  @override
  String get selectUsersForename => 'Forename';

  @override
  String get selectUsersSurname => 'Surname';

  @override
  String get selectUsersCreate => 'Create';

  @override
  String get selectUsersNameRequired => 'Enter both forename and surname';

  @override
  String get selectUsersCreatingPlaceholder => 'Creating placeholder';

  @override
  String get selectUsersCreatingPlaceholderSubtitle => 'Saving profile…';

  @override
  String get selectUsersCreatePlaceholderFailed =>
      'Could not create placeholder';

  @override
  String get selectUsersPlaceholderCreated =>
      'Placeholder created and selected';

  @override
  String selectUsersPlaceholderSubtitle(String location) {
    return 'Placeholder · $location';
  }

  @override
  String get volunteersShowPlaceholders => 'Placeholders';

  @override
  String get volunteersShowInactive => 'Hidden & archived';

  @override
  String get volunteersStatusActive => 'Active';

  @override
  String get volunteersStatusHidden => 'Hidden';

  @override
  String get volunteersStatusArchived => 'Archived';

  @override
  String get volunteersStatusLabel => 'Profile status';

  @override
  String get volunteersStatusHelper =>
      'Hidden and archived profiles stay out of People and new assignments. Past events still show their name. They cannot sign in.';

  @override
  String get editUserCopyEmail => 'Copy email';

  @override
  String get editUserEmailCopied => 'Email copied';

  @override
  String get volunteersStatusConfirmTitle => 'Change profile status?';

  @override
  String get volunteersStatusConfirmMessage =>
      'They will be removed from People and pickers, cannot sign in, and leader/admin permissions will be cleared. Past events and attendance still show their name.';

  @override
  String get volunteersInactiveProfileBanner =>
      'This profile is hidden from the directory';

  @override
  String get volunteersArchivedProfileBanner => 'This profile is archived';

  @override
  String get volunteersLoginInactive =>
      'Your volunteer profile is no longer active. Please contact an admin if you think this is a mistake.';

  @override
  String get volunteersEmptyInactive =>
      'No hidden or archived profiles to show';

  @override
  String get volunteersEmptyPlaceholders => 'No placeholder profiles to show';

  @override
  String get volunteersPlaceholderBadge => 'Placeholder';

  @override
  String get volunteersSortLabel => 'Sort';

  @override
  String get volunteersSortSurname => 'Surname';

  @override
  String get volunteersSortTags => 'Ministry';

  @override
  String get volunteersFilterLeaders => 'Leaders';

  @override
  String get volunteersFilterAdmins => 'Admins';

  @override
  String get volunteersFilterCellGroupLeaders => 'CG Leaders';

  @override
  String get volunteersEmptyRoles => 'No people match the selected roles';

  @override
  String get volunteersFilterTags => 'Ministry';

  @override
  String volunteersFilterTagsCount(int count) {
    return 'Ministry ($count)';
  }

  @override
  String get volunteersFilterTagsSheetTitle => 'Filter by ministry';

  @override
  String get volunteersFilterTagsSheetSubtitle =>
      'Show people in any of these ministries';

  @override
  String get volunteersSortTooltip => 'Sort people';

  @override
  String get volunteersFilterTooltip => 'Refine & sort';

  @override
  String get volunteersFilterSheetTitle => 'Refine & sort';

  @override
  String get volunteersFilterSheetSubtitle =>
      'Location, who is shown, and sort';

  @override
  String get volunteersShowInactiveSheetHint =>
      'Include hidden and archived profiles';

  @override
  String get volunteersFilterShowSection => 'Show';

  @override
  String get volunteersFilterAudienceHintEveryone =>
      'Everyone at this location, including people who only follow updates.';

  @override
  String get volunteersFilterAudienceHintPlaceholders =>
      'Names added before that person has signed in.';

  @override
  String get volunteersFilterAudienceHintBoth =>
      'Serving members and placeholders. People who only follow updates stay off this list.';

  @override
  String get volunteersEmptyServingAndPlaceholders =>
      'No serving members or placeholders to show';

  @override
  String get volunteersFilterLocationSection => 'Location';

  @override
  String get volunteersFilterServingSubtitle =>
      'People who serve in a ministry or lead groups';

  @override
  String get volunteersFilterRolesSection => 'Roles';

  @override
  String get volunteersFilterTeamsSection => 'Ministry';

  @override
  String volunteersShowingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get volunteersDirectoryIntro =>
      'Browse leaders and ministry members in the church family.';

  @override
  String get volunteersClearFilters => 'Clear filters';

  @override
  String volunteersShowing(String parts) {
    return 'Showing: $parts';
  }

  @override
  String get cellGroupsAssignLabel => 'Cell groups';

  @override
  String get cellGroupsAssignHint =>
      'Link this meeting to one or more cell groups (joint sessions allowed)';

  @override
  String get cellGroupsNoneAvailable =>
      'No active cell groups yet. Area admins can create them in the Cell Groups section.';

  @override
  String get cellGroupsNoneSelected => 'No cell groups selected';

  @override
  String get cellGroupsManage => 'Manage cell groups';

  @override
  String get cellGroupsSelectTitle => 'Select cell groups';

  @override
  String get cellGroupsSearchHint => 'Search cell groups...';

  @override
  String get cellGroupsSectionTitle => 'Cell Groups';

  @override
  String get cellGroupsTabOverview => 'Overview';

  @override
  String get cellGroupsTabGroups => 'Groups';

  @override
  String get cellGroupsOverviewHeadline => 'Life in small groups';

  @override
  String get cellGroupsOverviewIntro =>
      'Small gatherings outside the main service — Bible study, care, prayer, and discipleship, usually in homes.';

  @override
  String get cellGroupsActivityMore => 'More activity';

  @override
  String get cellGroupsOverviewVerseTitle => 'Scripture';

  @override
  String get cellGroupsOverviewVerseReference => 'Acts 2:42, 46–47';

  @override
  String get cellGroupsOverviewVerseBody =>
      '\"They devoted themselves to the apostles’ teaching and to fellowship, to the breaking of bread and to prayer… They continued to meet together… And the Lord added to their number daily those who were being saved.\"';

  @override
  String get cellGroupsOverviewImagePlaceholder => 'Image coming soon';

  @override
  String get cellGroupsMeetingLikeTitle => 'What a meeting is like';

  @override
  String get cellGroupsMeetingLikeBibleTitle => 'Bible study';

  @override
  String get cellGroupsMeetingLikeBibleBody =>
      'Read and talk through Scripture together';

  @override
  String get cellGroupsMeetingLikeCareTitle => 'Care and prayer';

  @override
  String get cellGroupsMeetingLikeCareBody => 'Look after one another and pray';

  @override
  String get cellGroupsMeetingLikeFellowshipTitle => 'Fellowship';

  @override
  String get cellGroupsMeetingLikeFellowshipBody =>
      'Share life in a small gathering, often in a home';

  @override
  String get cellGroupsFindTitle => 'Find a group';

  @override
  String get cellGroupsFindHint => 'See active groups in the catalogue.';

  @override
  String get cellGroupsFindBrowse => 'Browse groups';

  @override
  String cellGroupsFindMembershipHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your groups',
      one: 'Your group',
    );
    return '$_temp0';
  }

  @override
  String get cellGroupsActivityTitle => 'Activity';

  @override
  String get cellGroupsActivitySubtitle => 'Meetings linked to cell groups';

  @override
  String get cellGroupsActivityPastMeetings => 'Recent meetings';

  @override
  String get cellGroupsActivityPastMeetingsHint => 'Past 3 weeks';

  @override
  String get cellGroupsActivityPastAttendees => 'Attendees';

  @override
  String get cellGroupsActivityPastAttendeesHint => 'Checked in · past 3 weeks';

  @override
  String get cellGroupsActivityUpcoming => 'Coming up';

  @override
  String get cellGroupsActivityUpcomingHint => 'Today + next 6 days';

  @override
  String get cellGroupsActivityActiveGroupsLabel => 'Active groups';

  @override
  String get cellGroupsActivityTotalMembersLabel => 'Members in active groups';

  @override
  String get cellGroupsActivityGroupsMetLabel =>
      'Groups that met · past 3 weeks';

  @override
  String get cellGroupsActivityPausedGroupsLabel => 'Paused groups';

  @override
  String get cellGroupsActivityAvgAttendanceLabel =>
      'Avg attendance · past 3 weeks';

  @override
  String get cellGroupsActivityLoadError => 'Couldn’t load activity right now.';

  @override
  String get cellGroupsActivityRetry => 'Retry';

  @override
  String get activityTrendMetricAttendance => 'Attendance';

  @override
  String get activityTrendWeeklyHint => 'Weekly · last 3 months';

  @override
  String get activityTrendEmpty => 'No activity in this period.';

  @override
  String get churchHubActivityTrendTitle => 'Activity over time';

  @override
  String get churchHubActivityTrendSubtitle =>
      'Bulletin posts at this location';

  @override
  String get churchHubActivityTrendMetricPosts => 'Posts';

  @override
  String get cellGroupsActivityTrendTitle => 'Meetings over time';

  @override
  String get cellGroupsActivityTrendSubtitle =>
      'Cell group meetings linked on the bulletin';

  @override
  String get cellGroupsActivityTrendMetricMeetings => 'Meetings';

  @override
  String get cellGroupsDetailActivityTitle => 'Activity';

  @override
  String get cellGroupsDetailActivityTrendTitle => 'Meetings over time';

  @override
  String get cellGroupsDetailActivityTrendSubtitle =>
      'Bulletin posts linked to this group';

  @override
  String get cellGroupsEmpty => 'No cell groups yet.';

  @override
  String cellGroupsEmptyLocation(String location) {
    return 'No cell groups at $location yet.';
  }

  @override
  String cellGroupsAtLocationTitle(String location) {
    return '$location cell groups';
  }

  @override
  String get cellGroupsCreate => 'New cell group';

  @override
  String get cellGroupsEdit => 'Edit group';

  @override
  String get cellGroupsManageRoster => 'Manage cell members';

  @override
  String get cellGroupsMeetingTrail => 'Recent meetings';

  @override
  String get cellGroupsMeetingTrailEmpty => 'No linked meeting posts yet.';

  @override
  String get cellGroupsAddMeeting => 'Add meeting';

  @override
  String get cellGroupsSetupMeetingPosts => 'Set up meeting posts';

  @override
  String cellGroupsMeetingParentCaption(String title) {
    return 'Adds a meeting under $title';
  }

  @override
  String get cellGroupsMeetingParentMissing =>
      'The parent post for new meetings could not be found.';

  @override
  String get cellGroupsMeetingParentNotPeriod =>
      'That parent post is no longer a period parent.';

  @override
  String get cellGroupsMeetingParentLookupFailed =>
      'The parent post title could not be loaded.';

  @override
  String get cellGroupsMeetingLookupFailed =>
      'Could not look this up. Try again.';

  @override
  String get cellGroupsMeetingTemplateMissing =>
      'The meeting template for this group could not be found. An area admin can choose another on the group.';

  @override
  String get cellGroupsAddMeetingChecking => 'Checking the meeting setup…';

  @override
  String get cellGroupsMeetingPostsTitle => 'Meeting posts';

  @override
  String get cellGroupsMeetingPostsHelper =>
      'Leaders can add a meeting from this group\'s page when both are set.';

  @override
  String get cellGroupsMeetingParentLabel => 'Parent post';

  @override
  String get cellGroupsMeetingParentHelper =>
      'New meetings are filed under this period parent.';

  @override
  String get cellGroupsMeetingParentNotSet => 'Not set';

  @override
  String get cellGroupsMeetingParentInvalidTitle => 'Parent post';

  @override
  String get cellGroupsMeetingTemplateLabel => 'Meeting template';

  @override
  String get cellGroupsMeetingTemplateHelper =>
      'New meetings use this template. Link this group on the template so they also appear when someone starts from the template.';

  @override
  String get cellGroupsMeetingTemplateNotSet => 'Not set';

  @override
  String get cellGroupsMeetingTemplateInvalidTitle => 'Meeting template';

  @override
  String get cellGroupsMeetingTemplateInvalid =>
      'That meeting template could not be found.';

  @override
  String get cellGroupsMeetingLookingUp => 'Looking up…';

  @override
  String get cellGroupsMeetingTemplateUnlinkedTitle =>
      'Template is not linked to this group';

  @override
  String get cellGroupsMeetingTemplateUnlinkedBody =>
      'Meetings added from this group will still show in Recent meetings. Meetings started from the template elsewhere will not, until the template lists this group.';

  @override
  String get cellGroupsMeetingTemplateDenied =>
      'Only area admins can choose a meeting template.';

  @override
  String get cellGroupsMeetingTemplateLoading => 'Loading templates…';

  @override
  String get cellGroupsMeetingTemplateLoadFailed => 'Could not load templates';

  @override
  String get cellGroupsMeetingTemplateSearch => 'Search templates';

  @override
  String get cellGroupsMeetingTemplateClearHint =>
      'New meetings will not use a template';

  @override
  String get cellGroupsMeetingTemplateEmpty => 'No templates match.';

  @override
  String get cellGroupsMeetingTemplateLinked => 'Linked to this group';

  @override
  String get cellGroupsPickerDone => 'Done';

  @override
  String get cellGroupsMeetingClear => 'Clear';

  @override
  String cellGroupsMemberCount(int count) {
    return '$count members';
  }

  @override
  String get cellGroupsLeadersLabel => 'Leaders';

  @override
  String get cellGroupsRosterTitle => 'Regular members';

  @override
  String get cellGroupsAddMembers => 'Add members';

  @override
  String get cellGroupsRosterAddHint =>
      'Search for someone, or create a temporary profile if they are not listed.';

  @override
  String get cellGroupsStatusActive => 'Active';

  @override
  String get cellGroupsStatusPaused => 'Paused';

  @override
  String get cellGroupsStatusArchived => 'Archived';

  @override
  String get cellGroupsGuestSignInHint =>
      'Sign in to see more details about this group.';

  @override
  String get cellGroupsAboutTitle => 'About';

  @override
  String get cellGroupsPhotosTitle => 'Photos';

  @override
  String get cellGroupsPhotosHint =>
      'Add a wide group photo as the cover for the detail page. Catalogue tiles still show the first leader’s portrait.';

  @override
  String get cellGroupsPhotosEmpty => 'No photos yet.';

  @override
  String get cellGroupsAddPhoto => 'Add photo';

  @override
  String get cellGroupsCoverPhoto => 'Cover';

  @override
  String get cellGroupsSetAsCover => 'Tap to set as cover';

  @override
  String get cellGroupsPhotosImagesOnly =>
      'Cell groups only support images for now.';

  @override
  String get cellGroupsNameLabel => 'Name';

  @override
  String get cellGroupsNameHint => 'e.g. Young Adults';

  @override
  String get cellGroupsNameHelper =>
      'The public title on the Groups list and the group page.';

  @override
  String get cellGroupsNameRequired => 'Name is required';

  @override
  String get cellGroupsSummaryLabel => 'Summary';

  @override
  String get cellGroupsSummaryHint =>
      'Who this group is for, and what you usually do';

  @override
  String get cellGroupsSummaryHelper =>
      'Shown on the catalogue card and in About.';

  @override
  String get cellGroupsLocationLabel => 'Location';

  @override
  String get cellGroupsLocationHelper =>
      'Church area this group belongs to (Belfast, Portadown, or North Coast).';

  @override
  String get cellGroupsPostcodeLabel => 'Postcode';

  @override
  String get cellGroupsPostcodeHint => 'e.g. BT37 or BT37 0AB';

  @override
  String get cellGroupsPostcodeHelper =>
      'Optional. A full postcode or just the first half (BT37) is public and used to find the nearest group. Leave blank to stay off the map.';

  @override
  String get cellGroupsPostcodeInvalid =>
      'Enter a UK postcode or area code (e.g. BT37), or leave this blank.';

  @override
  String get cellGroupsPostcodeLookupFailed =>
      'Could not check that postcode. Check it and try again.';

  @override
  String get cellGroupsListSearchHint => 'Search by name or postcode';

  @override
  String get cellGroupsSearchInvalidPostcodeTitle => 'Not a valid postcode';

  @override
  String get cellGroupsSearchInvalidPostcodeBody =>
      'Try a full UK postcode such as BT9 6AB, or an area code such as BT9.';

  @override
  String get cellGroupsSearchNoNearbyTitle => 'No groups near that postcode';

  @override
  String get cellGroupsSearchNoNearbyBody =>
      'Only groups that have added a postcode can appear in nearest results. Search by name, or browse the full list.';

  @override
  String get cellGroupsSearchNoNameMatchesTitle => 'No matching groups';

  @override
  String get cellGroupsSearchNoNameMatchesBody =>
      'Try another name, or enter a postcode to see the nearest groups.';

  @override
  String get cellGroupsSearchLookupFailedTitle =>
      'Could not look up that postcode';

  @override
  String get cellGroupsSearchLookupFailedBody =>
      'Check your connection and try again.';

  @override
  String cellGroupsDistanceMiles(String miles) {
    return '$miles miles';
  }

  @override
  String get cellGroupsDistanceUnderPointOne => '< 0.1 miles';

  @override
  String get cellGroupsEditorWhenWhereTitle => 'When and where';

  @override
  String get cellGroupsEditorWhenWhereHelper =>
      'Church area and usual meeting time. An optional postcode (or BT37) places the group on the map.';

  @override
  String get cellGroupsUnknownLeader => 'Unknown leader';

  @override
  String get cellGroupsRemove => 'Remove';

  @override
  String get cellGroupsWeekdayLabel => 'Meeting weekday';

  @override
  String get cellGroupsWeekdayHelper =>
      'Usual day this group meets. Leave unset if it varies.';

  @override
  String get cellGroupsWeekdayNotSet => 'Not set';

  @override
  String get cellGroupsTimeLabel => 'Meeting time';

  @override
  String get cellGroupsTimeHint => 'e.g. 19:30';

  @override
  String get cellGroupsTimeHelper =>
      'Usual start time, shown with the weekday on the Groups list.';

  @override
  String get cellGroupsStatusLabel => 'Status';

  @override
  String get cellGroupsStatusHelper =>
      'Active groups appear in the catalogue. Paused groups stay listed as paused. Archived groups are hidden.';

  @override
  String get cellGroupsLeadersHint =>
      'People who lead this group. Catalogue tiles use the first leader’s portrait.';

  @override
  String get cellGroupsChooseLeaders => 'Manage leaders';

  @override
  String get bulletinSortFilterTitle => 'Sort & Filter';

  @override
  String get bulletinSortFilterSubtitle => 'Choose how to organize your events';

  @override
  String get bulletinSortTooltip => 'Sort & Filter';

  @override
  String get bulletinSortSection => 'Sort';

  @override
  String get bulletinSortRelevancy => 'Relevancy';

  @override
  String get bulletinSortRelevancySubtitle =>
      'Next few events, then recent past';

  @override
  String get bulletinSortSoonest => 'Soonest first';

  @override
  String get bulletinSortSoonestSubtitle =>
      'Upcoming events first, then recent past';

  @override
  String get bulletinSortLatest => 'Latest first';

  @override
  String get bulletinSortLatestSubtitle => 'Recent past first, then upcoming';

  @override
  String get bulletinSortRecent => 'Recently updated';

  @override
  String get bulletinSortRecentSubtitle => 'Newest creates and edits first';

  @override
  String get bulletinShowSection => 'Show';

  @override
  String get bulletinShowAll => 'All posts';

  @override
  String get bulletinShowUpcoming => 'Upcoming';

  @override
  String get bulletinShowPast => 'Past';

  @override
  String get bulletinShowUndated => 'No date';

  @override
  String get bulletinShowBookmarks => 'Bookmarks';

  @override
  String get bulletinLocationSection => 'Location';

  @override
  String get bulletinLocationSubtitle => 'Show posts for a specific place';

  @override
  String get bulletinTagsSubtitle => 'Narrow the bulletin by content type';

  @override
  String bulletinShowing(String parts) {
    return 'Showing: $parts';
  }

  @override
  String get bulletinClearFilters => 'Clear filters';

  @override
  String get bulletinEmptyTitle => 'No Events Found';

  @override
  String get bulletinEmptyBody =>
      'There are no events matching your current filters.\nTry adjusting your sort or filters.';

  @override
  String get bulletinChangeFilter => 'Change Filter';

  @override
  String get bulletinBookmarksHelpTitle => 'Bookmarked Posts';

  @override
  String get bulletinBookmarksHelpBody =>
      'You will be notified of updates made to the posts you bookmark.\n\nTo bookmark a post, tap and hold on any event card.';

  @override
  String get bulletinBookmarksHelpTooltip => 'Learn about bookmarks';

  @override
  String get myPostsTitle => 'My Posts';

  @override
  String get myPostsHelpTitle => 'My Posts';

  @override
  String get myPostsHelpBody =>
      'Posts where you are the author or a contributor appear here — handy for finding posts you can edit.\n\nUse sort and filter to narrow by date, location, or tags. The list defaults to recently updated.';

  @override
  String get myPostsEmptyTitle => 'No posts yet';

  @override
  String get myPostsEmptyBody =>
      'When you create or contribute to a post, it will show up here.';

  @override
  String get myPostsLoading => 'Loading posts…';

  @override
  String get myPostsFetching => 'Fetching posts…';

  @override
  String get myPostsCleaning => 'Cleaning up posts…';

  @override
  String get myPostsDone => 'Done';

  @override
  String get myPostsLoadError => 'Could not load posts';

  @override
  String get churchInfoPageTitle => 'Church Info';

  @override
  String get churchInfoNotFound => 'No church information found.';

  @override
  String get churchInfoEditTooltip => 'Edit church info';

  @override
  String get churchInfoLoadError => 'Could not load church';

  @override
  String get churchHubOpenMaps => 'Open in Maps';

  @override
  String get churchHubLocationUnset => 'Location not set';

  @override
  String get churchHubSetLocationHint =>
      'Set a location when editing to show posts, cell groups, and people for this church.';

  @override
  String get churchHubSnapshotTitle => 'At this location';

  @override
  String get churchHubPostsLabel => 'Posts';

  @override
  String get churchHubPostsHint => 'Last 3 months';

  @override
  String get churchHubCellGroupsLabel => 'Cell Groups';

  @override
  String get churchHubCellGroupsHint => 'Active and paused';

  @override
  String get churchHubPeopleLabel => 'People';

  @override
  String get churchHubPeopleHint => 'Profiles here';

  @override
  String get churchHubRecentPosts => 'Recent posts';

  @override
  String get churchHubCellGroupsHere => 'Cell Groups here';

  @override
  String get churchHubNoRecentPosts => 'No posts in the last 3 months.';

  @override
  String get churchHubNoCellGroups => 'No cell groups at this location yet.';

  @override
  String churchHubMorePosts(int count) {
    return 'And $count more';
  }

  @override
  String churchHubViewAllCellGroups(int count) {
    return 'View all $count cell groups';
  }

  @override
  String get churchHubStatsError => 'Could not load location activity.';

  @override
  String get churchHubStatsRetry => 'Retry';

  @override
  String get churchHubSeeStatistics => 'See statistics';

  @override
  String get churchLocationStatsTitle => 'Statistics';

  @override
  String get churchLocationStatsLoading => 'Loading statistics…';

  @override
  String get churchLocationStatsPeopleTitle => 'People';

  @override
  String get churchLocationStatsPeopleSubtitle => 'Profiles at this location';

  @override
  String get churchLocationStatsPeopleEmpty =>
      'No profiles at this location yet.';

  @override
  String get churchLocationStatsInMinistry => 'In a ministry';

  @override
  String get churchLocationStatsInMinistryHint => 'At least one ministry';

  @override
  String get churchLocationStatsNotInMinistry => 'Not in a ministry';

  @override
  String get churchLocationStatsNotInMinistryHint => 'No ministry listed';

  @override
  String get churchLocationStatsLeaders => 'Leaders';

  @override
  String get churchLocationStatsLeadersHint => 'Leader or area admin';

  @override
  String get churchLocationStatsMinistryHint =>
      'A person in more than one ministry is counted in each.';

  @override
  String get churchLocationStatsMembersListed => 'Members listed';

  @override
  String get churchLocationStatsMembersListedHint => 'Across these groups';

  @override
  String get churchLocationStatsAverageSize => 'Average size';

  @override
  String get churchLocationStatsAverageSizeHint => 'Members listed per group';

  @override
  String get churchLocationStatsGroupsDoubleCount =>
      'Someone in more than one group is counted in each.';

  @override
  String get churchLocationStatsMeetings => 'Cell group meetings';

  @override
  String get churchLocationStatsMeetingsHint => 'Posts linked to a group';

  @override
  String get churchLocationStatsOtherPosts => 'Other posts';

  @override
  String get churchLocationStatsOtherPostsHint => 'Not linked to a group';

  @override
  String get churchLocationStatsAttendance => 'Attendance';

  @override
  String get churchLocationStatsAttendanceHint => 'Total on these posts';

  @override
  String get churchLocationStatsAverageAttendance => 'Average attendance';

  @override
  String get churchLocationStatsAverageAttendanceHint =>
      'Per post, including none recorded';

  @override
  String get churchLocationStatsInterested => 'Interested';

  @override
  String get churchLocationStatsInterestedHint => 'Total on these posts';

  @override
  String get churchLocationStatsNoTag => 'No tag';

  @override
  String get churchLocationStatsPostTagHint =>
      'A post with more than one tag is counted in each.';

  @override
  String get churchLocationStatsPostsSubtitle =>
      'Last 3 months and the coming week';

  @override
  String get churchLocationStatsUpcomingTitle => 'Coming up';

  @override
  String get churchLocationStatsUpcomingPosts => 'Upcoming posts';

  @override
  String get churchLocationStatsUpcomingPostsHint => 'Today + next 6 days';

  @override
  String get churchLocationStatsUpcomingFootnote =>
      'Not added into the attendance average. A post today is also counted in the last 3 months.';

  @override
  String get churchLocationStatsTrendSubtitle =>
      'Last 3 months at this location';

  @override
  String get churchLocationStatsUniquePeople => 'Different people';

  @override
  String get churchLocationStatsUniquePeopleHint => 'Each person once';

  @override
  String get churchHubAboutTitle => 'About';

  @override
  String get churchHubPagesTitle => 'More about this church';

  @override
  String get churchHubNoPages => 'No extra pages yet.';

  @override
  String get churchHubAddPage => 'Add page';

  @override
  String get churchHubAddPageDescription =>
      'Add a page for getting here, Sunday service, or other details.';

  @override
  String get churchHubPagesError => 'Could not load extra pages.';

  @override
  String get churchHubPagesRetry => 'Retry';

  @override
  String get churchHubPastorsTitle => 'Pastors & History';

  @override
  String get churchHubPlantersTitle => 'Planters & History';

  @override
  String get churchHubUnknownPastor => 'Unknown pastor';

  @override
  String get churchHubUnknownPlanter => 'Unknown planter';

  @override
  String get churchHubFindUsTitle => 'Find us';

  @override
  String get churchHubFindUsSubtitle => 'Location, address, and maps';

  @override
  String get churchHubPastorsSubtitle =>
      'The team and the story of this church';

  @override
  String get churchHubPlantersSubtitle =>
      'The team and the story of this outreach';

  @override
  String get churchHubLearnAboutPastors => 'Read more';

  @override
  String get churchHubLearnAboutPlanters => 'Read more';

  @override
  String get churchPastorsPageTitle => 'Pastors & History';

  @override
  String get churchPlantersPageTitle => 'Planters & History';

  @override
  String get churchHubOutreachBadge => 'Outreach';

  @override
  String churchesTabOutreachOf(String parentTitle) {
    return 'Outreach of $parentTitle';
  }

  @override
  String get churchesTabMainSectionTitle => 'Churches';

  @override
  String get churchesTabOutreachSectionTitle => 'Outreaches';

  @override
  String get churchHubParentChurchTitle => 'Parent church';

  @override
  String get churchHubParentChurchSubtitle => 'This outreach belongs to';

  @override
  String get churchHubOutreachesTitle => 'Outreaches';

  @override
  String get churchHubOutreachesSubtitle => 'Growing toward a full church';

  @override
  String get churchHubNoOutreaches => 'No outreaches yet.';

  @override
  String get churchHubAddOutreach => 'Add outreach';

  @override
  String get churchHubAddOutreachDescription =>
      'Add a baby church with church planters.';

  @override
  String get churchHubOutreachFindUsEmpty => 'No address or maps link yet.';

  @override
  String get churchHubGalleryTitle => 'Gallery';

  @override
  String get churchHubGallerySubtitle => 'Photos from this church';

  @override
  String get churchHubSnapshotSubtitle => 'Activity at this location';

  @override
  String get churchHubPagesSubtitle => 'Getting here, Sunday service, and more';

  @override
  String get churchHubRecentPostsSubtitle => 'From the last 3 months';

  @override
  String get churchHubCellGroupsSubtitle => 'Meeting at this location';

  @override
  String get churchEditorChurchCardTitle => 'Church';

  @override
  String get churchEditorOutreachCardTitle => 'Outreach';

  @override
  String get churchEditorSummaryLabel => 'Subtitle';

  @override
  String get churchEditorSummaryHelperChurch =>
      'Shown under the title. Leave blank for the title only.';

  @override
  String get churchEditorSummaryHelperOutreach =>
      'Shown under the title. Leave blank to name the parent church.';

  @override
  String get churchEditorStatusCardTitle => 'Status';

  @override
  String get churchEditorVisibilityLabel => 'Visibility';

  @override
  String get churchEditorVisibilityHelper =>
      'Active churches appear in the Churches list. Hidden churches stay saved so you can enable them again. Delete removes the record permanently.';

  @override
  String get churchEditorVisibilityActive => 'Active';

  @override
  String get churchEditorVisibilityHidden => 'Hidden';

  @override
  String get churchesTabHiddenBadge => 'Hidden';

  @override
  String get churchInfoHiddenBanner =>
      'This church is hidden from the Churches list. Set Visibility to Active to show it again.';

  @override
  String get churchEditorKindChurch => 'Full church';

  @override
  String get churchEditorKindChurchHint =>
      'Appears in the Churches list and uses its own location.';

  @override
  String get churchEditorKindOutreach => 'Outreach';

  @override
  String get churchEditorKindOutreachHint =>
      'Listed on the parent church hub until promoted.';

  @override
  String get churchEditorParentChurchLabel => 'Parent church';

  @override
  String get churchEditorPromoteToChurch => 'Promote to full church';

  @override
  String get churchEditorDemoteToOutreach => 'Demote to outreach';

  @override
  String get churchEditorCancel => 'Cancel';

  @override
  String get churchEditorPromoteConfirmTitle => 'Promote to full church?';

  @override
  String get churchEditorPromoteConfirmBody =>
      'This outreach will leave its parent and need its own location before you save.';

  @override
  String get churchEditorPromoteBlockedTitle => 'Cannot promote';

  @override
  String get churchEditorDemoteConfirmTitle => 'Demote to outreach?';

  @override
  String get churchEditorDemoteConfirmBody =>
      'This church will sit under a parent and lose its location assignment. Choose the parent church.';

  @override
  String get churchEditorDemoteBlockedTitle => 'Cannot demote';

  @override
  String get churchEditorDemoteNoParent =>
      'Add another full church first to use as the parent.';

  @override
  String get churchEditorValidationTitle => 'Check church details';

  @override
  String get churchEditorLocationConflictTitle => 'Location already used';

  @override
  String churchEditorLocationConflictBody(String location, String churchTitle) {
    return 'Location “$location” is already used by $churchTitle. Each church must have its own location.';
  }

  @override
  String get churchEditorDeleteBlockedTitle => 'Cannot delete';

  @override
  String get churchEditorDeleteBlockedBody =>
      'Promote or delete this church’s outreaches first.';

  @override
  String get churchEditorLocationLabel => 'Location';

  @override
  String get churchEditorLocationHelper =>
      'Each church must use a unique location from the catalogue.';

  @override
  String get churchEditorOutreachLocationHint =>
      'No catalogue location until this is a full church.';

  @override
  String get churchEditorAddressLabel => 'Address';

  @override
  String get churchEditorMapsLabel => 'Maps URL';

  @override
  String get churchEditorMapsHelpTooltip => 'Maps URL help';

  @override
  String get churchEditorPinHint =>
      'Pin starts at the postcode. Adjust it if the building is nearby.';

  @override
  String get churchEditorAdjustPin => 'Adjust pin';

  @override
  String get churchEditorAdjustPinTitle => 'Adjust pin';

  @override
  String get churchEditorAdjustPinHelp =>
      'Move the map, then tap where the building is.';

  @override
  String get churchEditorPostcodeInvalid =>
      'That postcode could not be found. Check the address and try again.';

  @override
  String get churchEditorPostcodeLookupFailed =>
      'Could not place the pin. Check your connection and try again.';

  @override
  String get mapApproximateArea => 'Approximate area';

  @override
  String get mapApproximateAreas => 'Approximate areas';

  @override
  String get mapAttribution => '© OpenStreetMap';

  @override
  String get mapLoadFailed => 'Map could not be loaded.';

  @override
  String get mapRetry => 'Try again';

  @override
  String get churchEditorVisitCardTitle => 'Find us';

  @override
  String get churchEditorSocialsCardTitle => 'Socials';

  @override
  String get churchEditorSocialsEmptyHint => 'No social links yet.';

  @override
  String get churchEditorAddSocial => 'Add social link';

  @override
  String get churchEditorRemoveSocial => 'Remove';

  @override
  String get churchEditorSocialPlatformLabel => 'Platform';

  @override
  String get churchEditorSocialUrlLabel => 'Link or email';

  @override
  String get churchHubSocialsTitle => 'Socials';

  @override
  String get churchHubSocialsSubtitle => 'Follow and get in touch';

  @override
  String get churchSocialFacebook => 'Facebook';

  @override
  String get churchSocialInstagram => 'Instagram';

  @override
  String get churchSocialYoutube => 'YouTube';

  @override
  String get churchSocialX => 'X';

  @override
  String get churchSocialTiktok => 'TikTok';

  @override
  String get churchSocialWhatsapp => 'WhatsApp';

  @override
  String get churchSocialWebsite => 'Website';

  @override
  String get churchSocialEmail => 'Email';

  @override
  String get churchSocialOther => 'Link';

  @override
  String get churchEditorPastorsCardTitle => 'Pastors';

  @override
  String get churchEditorPlantersCardTitle => 'Planters';

  @override
  String get churchEditorChoosePastors => 'Manage pastors';

  @override
  String get churchEditorChoosePlanters => 'Manage church planters';

  @override
  String get churchEditorPastorsImageLabel => 'Pastors image URL';

  @override
  String get churchEditorPlantersImageLabel => 'Planters image URL';

  @override
  String get churchEditorMediaCardTitle => 'Media';

  @override
  String get churchEditorCoverCardTitle => 'Cover photo';

  @override
  String get churchEditorGalleryMoreTitle => 'Gallery';

  @override
  String get churchEditorWriteUpMoreTitle => 'Pastors & History write-up';

  @override
  String get churchEditorWriteUpMoreTitleOutreach =>
      'Planters & History write-up';

  @override
  String get churchEditorSocialsMoreSubtitle =>
      'Optional links shown on the hub';

  @override
  String get churchEditorMoreOptions => 'More options';

  @override
  String get churchEditorPastorsBodyLabel =>
      'About the pastors and this church';

  @override
  String get churchEditorPlantersBodyLabel =>
      'About the planters and this outreach';

  @override
  String get churchEditorSave => 'Save';

  @override
  String get openPostPageTitle => 'Post';

  @override
  String get openPostLoading => 'Loading post…';

  @override
  String get openPostNotFoundTitle => 'Post not found';

  @override
  String get openPostNotFoundBody =>
      'This post may have been removed, or the link may be incorrect.';

  @override
  String get openPostLoadErrorTitle => 'Could not load post';

  @override
  String get sharePostTooltip => 'Share';

  @override
  String get sharePostSheetTitle => 'Share post';

  @override
  String get sharePostSheetSubtitle => 'Send the link, the write-up, or a PDF';

  @override
  String get sharePostLinkTitle => 'Share link';

  @override
  String get sharePostLinkSubtitle => 'The address for this post';

  @override
  String get sharePostWriteUpTitle => 'Share the write-up';

  @override
  String get sharePostWriteUpSubtitle => 'Title, link, and the About text';

  @override
  String get sharePostPdfTitle => 'Share PDF';

  @override
  String get sharePostPdfSubtitle =>
      'Title, link, and the About text with formatting';

  @override
  String get sharePdfPreparing => 'Preparing the PDF…';

  @override
  String get sharePdfPictureFailed => 'Picture could not be included';

  @override
  String get sharePdfFailed => 'Could not share the PDF';

  @override
  String get sharePostLinkCopied => 'Link copied';

  @override
  String get sharePostCopyDialogTitle => 'Share post';

  @override
  String get sharePostCopyDialogMessage =>
      'Your browser may not support native sharing but you can still copy the content to your clipboard:';

  @override
  String get sharePostCopied => 'Copied to clipboard!';

  @override
  String get sharePostCopyAction => 'Copy';

  @override
  String get sharePostExtractFailed => 'Unable to extract post content';

  @override
  String get openPersonPageTitle => 'Profile';

  @override
  String get openPersonLoading => 'Loading profile…';

  @override
  String get openPersonNotFoundTitle => 'Profile not found';

  @override
  String get openPersonNotFoundBody =>
      'This profile may be hidden, or the link may be incorrect.';

  @override
  String get openPersonLoadErrorTitle => 'Could not load profile';

  @override
  String get notificationViewPost => 'View post';

  @override
  String get notificationViewPage => 'View page';

  @override
  String get notificationViewSurvey => 'View survey';

  @override
  String get notificationViewDevotional => 'View journal';

  @override
  String get notificationDismiss => 'Ok';

  @override
  String get scheduleEmptyTitle => 'Nothing scheduled yet';

  @override
  String get scheduleEmptyBodyEditor =>
      'Add schedule items from the edit menu and they will appear here on the timeline.';

  @override
  String get scheduleEmptyBodyViewer =>
      'The running order for this post has not been shared yet.';

  @override
  String get scheduleWholeEventLabel => 'Whole event';

  @override
  String get scheduleWholeEventHint =>
      'Covers the whole post, not one turn in the running order.';

  @override
  String get scheduleCallTimeLabel => 'Call time';

  @override
  String get scheduleCallTimeFinishLabel => 'Finish';

  @override
  String get scheduleClearTime => 'Clear time';

  @override
  String get scheduleTimeOptional => 'Optional';

  @override
  String scheduleStartsAt(String time) {
    return 'From $time';
  }

  @override
  String scheduleUseAssignees(String title) {
    return 'Use $title';
  }

  @override
  String get scheduleAllEventSectionTitle => 'All event';

  @override
  String scheduleAllEventArrangeHint(String title) {
    return '\"$title\" runs for most of the event, so it stays out of the running order';
  }

  @override
  String get scheduleUntimedSectionTitle => 'Without a time';

  @override
  String get scheduleNoTimeSet => 'No time set';

  @override
  String get scheduleStaffOnly => 'Not shown to guests';

  @override
  String get scheduleEditTask => 'Edit Task';

  @override
  String scheduleParallelCount(int count) {
    return '+$count parallel';
  }

  @override
  String get scheduleParallelSheetTitle => 'Running in parallel';

  @override
  String get scheduleParallelSheetSubtitle =>
      'These items overlap others already on the timeline';

  @override
  String get scheduleArrangeTitle => 'Arrange schedule';

  @override
  String get scheduleArrangeSubtitle =>
      'Drag items to reorder the running time';

  @override
  String get postEditMenuTitle => 'Edit post';

  @override
  String get postEditMenuSubtitle =>
      'Update the write-up, photos, and who was there';

  @override
  String get postEditContentSection => 'Content';

  @override
  String get postEditPeopleSection => 'People';

  @override
  String get postEditAboutTitle => 'Edit About';

  @override
  String get postEditAboutSubtitle => 'Update the post write-up';

  @override
  String get postEditTitleDetailsTitle => 'Edit title & details';

  @override
  String get postEditTitleDetailsSubtitle => 'Title, date, and location';

  @override
  String get postEditMediaTitle => 'Edit Media';

  @override
  String get postEditMediaSubtitle => 'Photos, videos, and the cover';

  @override
  String get postEditPeopleTitle => 'People';

  @override
  String get postEditPeopleSubtitle => 'Interest and attendance';

  @override
  String get postEditScheduleTitle => 'Schedule';

  @override
  String get postEditScheduleSubtitle =>
      'Add a slot, reorder, or apply a preset';

  @override
  String get postEditTeamTitle => 'Team';

  @override
  String get postEditTeamSubtitle => 'Speakers and who can edit';

  @override
  String get postEditMoreTitle => 'More';

  @override
  String get postEditMoreSubtitle => 'Expected attendance and other tools';

  @override
  String get postEditMoreSubtitleLeader =>
      'Attendance, related posts, and notify';

  @override
  String get postEditAddScheduleTitle => 'Add Schedule';

  @override
  String get postEditAddScheduleSubtitle => 'Add a program role or time slot';

  @override
  String get postEditApplySchedulePresetTitle => 'Apply schedule preset';

  @override
  String get postEditApplySchedulePresetSubtitle =>
      'Replace the running order from a template';

  @override
  String get postEditSpeakersTitle => 'Speakers';

  @override
  String get postEditSpeakersSubtitle =>
      'Up to 3. The first is the cover photo';

  @override
  String get postEditContributorsTitle => 'Manage contributors';

  @override
  String get postEditContributorsSubtitle => 'Who can edit this post';

  @override
  String get postEditApplyExpectedAttendanceTitle =>
      'Apply expected attendance';

  @override
  String get postEditApplyExpectedAttendanceSubtitle =>
      'Replace expected people from a template';

  @override
  String get postEditNotifySection => 'Notify';

  @override
  String get postEditBroadcastTitle => 'Broadcast';

  @override
  String get postEditBroadcastSubtitle => 'Notify this post\'s topics';

  @override
  String get postEditScheduledMembersTitle => 'Scheduled members';

  @override
  String get postEditScheduledMembersSubtitle =>
      'Notify people assigned on the schedule';

  @override
  String get postEditRelatedTitle => 'Create related posts';

  @override
  String get postEditRelatedPageTitle => 'Related posts';

  @override
  String get postEditRelatedSubtitle => 'A child post, or several at once';

  @override
  String get postEditRelatedWithSiblingSubtitle =>
      'A sibling, a child, or several at once';

  @override
  String get postEditCreateSiblingTitle => 'Create Sibling Post';

  @override
  String get postEditCreateSiblingSubtitle => 'New post under the same parent';

  @override
  String get postEditCreateChildTitle => 'Create Child Post';

  @override
  String get postEditCreateChildSubtitle => 'New related post under this one';

  @override
  String get postEditBulkCreateTitle => 'Bulk Create Related Posts';

  @override
  String get postEditBulkCreateSubtitle =>
      'Create several related posts at once';

  @override
  String get relatedPostsEmpty => 'No related posts';

  @override
  String get relatedPostsEmptyCategory => 'No posts in this category';

  @override
  String get relatedPostsLoading => 'Loading related posts…';

  @override
  String get relatedPostsFetching => 'Fetching related posts…';

  @override
  String get relatedPostsDone => 'Done';

  @override
  String get relatedPostsLoadError => 'Could not load related posts';

  @override
  String get relatedPostsFilterAll => 'All';

  @override
  String get relatedPostsFilterParent => 'Parent';

  @override
  String get relatedPostsFilterSiblings => 'Siblings';

  @override
  String get relatedPostsFilterChildren => 'Children';

  @override
  String get editGalleryMoreWaysToAddTitle => 'More ways to add';

  @override
  String get editGalleryMoreWaysToAddSubtitle =>
      'Folder link, or one image or video';

  @override
  String get editGalleryChooseFromThisMonth => 'Choose from this month';

  @override
  String get editGalleryYourPhotos => 'Your photos';

  @override
  String get editGalleryEmptyBodyPersonal =>
      'Upload photos or choose from your folder. A shared folder or a pasted link is under More ways to add.';

  @override
  String get editGallerySharedMonthFolder => 'Shared month folder';

  @override
  String get editGallerySharedMonthFolderSubtitle =>
      'Services or cell groups, this month or last';

  @override
  String get editGalleryMoreWaysToAddSubtitlePersonal =>
      'Shared folder, a folder link, or one image or video';

  @override
  String get editGalleryUploadPhotos => 'Upload photos';

  @override
  String get editGalleryMoreWaysToAddButton => 'More ways to add';

  @override
  String get editGalleryBulkAddFromFolder => 'Bulk add from a folder';

  @override
  String get editGalleryBulkAddFromFolderSubtitle =>
      'Paste an event folder link';

  @override
  String get editGalleryAddImage => 'Add image';

  @override
  String get editGalleryAddImageSubtitle => 'Paste a single image link';

  @override
  String get editGalleryAddVideo => 'Add video';

  @override
  String get editGalleryAddVideoSubtitle => 'Paste a single video link';

  @override
  String get editGalleryKeyMediaTitle => 'On the post card';

  @override
  String editGalleryKeyMediaSubtitle(int count, int max) {
    return '$count/$max items · first image is the cover';
  }

  @override
  String get editGalleryShownOnBulletinCard => 'Shown on the bulletin card';

  @override
  String get editGalleryChangeCover => 'Change cover';

  @override
  String get editGalleryNothingOnCard => 'Nothing on the card yet';

  @override
  String get editGalleryNothingOnCardHint =>
      'Add photos below, then mark one for the card';

  @override
  String get editGalleryCoverBadge => 'Cover';

  @override
  String get editGalleryOnTheCardBadge => 'On the card';

  @override
  String get editGalleryMakeCover => 'Make cover';

  @override
  String get editGalleryAddToCard => 'Add to card';

  @override
  String get editGalleryRemoveFromCard => 'Remove from card';

  @override
  String get editGalleryMoveEarlier => 'Move earlier';

  @override
  String get editGalleryMoveLater => 'Move later';

  @override
  String get editGalleryEditCaption => 'Edit caption';

  @override
  String get editGalleryEditVideoThumbnail => 'Edit video thumbnail';

  @override
  String get editGalleryDeleteMedia => 'Delete';

  @override
  String get editGalleryItemActionsTitle => 'Photo options';

  @override
  String get editGalleryItemActionsSubtitle =>
      'Cover, card, order, caption, or delete';

  @override
  String editGalleryCardFullSnack(int max) {
    return 'The card is full ($max). Remove one first.';
  }

  @override
  String get editGalleryPostMediaTitle => 'Photos';

  @override
  String editGalleryPostMediaSubtitle(int count) {
    return '$count · shown on the Media tab';
  }

  @override
  String get editGalleryEmptyTitle => 'No photos yet';

  @override
  String get editGalleryEmptyBody =>
      'Choose photos from this month’s shared folder. Other add options are under More ways to add.';

  @override
  String get addMediaPasteALink => 'Paste a link';

  @override
  String get addMediaUploadPhoto => 'Upload photo';

  @override
  String get addMediaChooseExisting => 'Choose existing';

  @override
  String get quillInsertImageTitle => 'Insert image';

  @override
  String get quillInsertImageTooltip => 'Insert image';

  @override
  String get quillInsertImageChooserSubtitle =>
      'Upload a photo, choose one from your folder, or paste a link';

  @override
  String get quillInsertImageUploadSubtitle =>
      'Add a new photo to this month’s folder';

  @override
  String get quillInsertImageChooseSubtitle => 'Photos already in your folder';

  @override
  String get quillInsertImagePasteSubtitle =>
      'A public HTTPS link, including a Drive share';

  @override
  String get quillNoPhotosYetTitle => 'No photos yet';

  @override
  String get quillNoPhotosYetOfferUpload =>
      'Your folder does not have any photos yet. Upload one now?';

  @override
  String get personalDriveCouldNotOpenPhoto => 'Could not open that photo';

  @override
  String get personalDrivePhotoTooLargeTitle => 'Photo is too large';

  @override
  String get personalDrivePhotoTooLargeBody =>
      'This photo is over 15 MB. Choose a smaller one.';

  @override
  String get personalDriveCouldNotOpenFolder =>
      'Could not open your photo folder';

  @override
  String get personalDriveCompressing => 'Compressing…';

  @override
  String get personalDriveUploading => 'Uploading…';

  @override
  String get personalDriveUploadFailed => 'Upload failed';

  @override
  String get personalDriveUploadDone => 'Done';

  @override
  String get personalDriveLoadingPhotos => 'Loading photos…';

  @override
  String get personalDriveCouldNotLoadPhotos => 'Could not load photos';

  @override
  String get addMediaUrlLabel => 'Media URL';

  @override
  String get addMediaUrlHint => 'Tap to paste URL from clipboard';

  @override
  String get addMediaOpenGoogleDrive => 'Open Google Drive';

  @override
  String get addMediaLeaderSteps =>
      '1. Upload a photo or choose existing  ·  2. The link is checked  ·  3. Add';

  @override
  String get addMediaPasteSteps =>
      '1. Paste a public URL  ·  2. The link is checked  ·  3. Add';

  @override
  String get scheduleArrangeDone => 'Done';

  @override
  String get scheduleArrangeEmpty =>
      'Add timed schedule items before arranging them.';

  @override
  String get scheduleArrangeModeCascade => 'Cascade';

  @override
  String get scheduleArrangeModeParallel => 'Parallel';

  @override
  String get scheduleArrangeCascadeHint =>
      'Long press an item and drag it. Anything it lands on moves later to keep the running order.';

  @override
  String get scheduleArrangeParallelHint =>
      'Long press an item and drag it. Everything else keeps its time, so items can run at the same time.';

  @override
  String get showFullSurnameToGuestsTitle => 'Full Surname for Guests';

  @override
  String get showFullSurnameToGuestsSubtitle =>
      'People who are not signed in see your first name and surname initial, unless this is on.';

  @override
  String get showFullSurnameToGuestsOn => 'On';

  @override
  String get showFullSurnameToGuestsOff => 'Off';

  @override
  String get showFullSurnameToGuestsSaveFailed =>
      'Could not update that setting. Try again.';

  @override
  String scheduleArrangeDragHint(String title) {
    return 'Long press \"$title\" to drag it';
  }

  @override
  String get notificationSchedulesMenuTitle => 'Scheduled Notifications';

  @override
  String get notificationSchedulesMenuSubtitle => 'Reminders from tagged posts';

  @override
  String get notificationSchedulesTitle => 'Scheduled Notifications';

  @override
  String get notificationSchedulesEmptyTitle => 'No reminders yet';

  @override
  String get notificationSchedulesEmptyBody =>
      'Add a reminder for a post tag at one location. The next matching post is sent on its own.';

  @override
  String get notificationSchedulesAdd => 'Add reminder';

  @override
  String get notificationSchedulesAddTitle => 'New reminder';

  @override
  String get notificationSchedulesEditTitle => 'Edit reminder';

  @override
  String get notificationSchedulesEditSubtitle =>
      'One post tag at one location. The next matching post is sent to that site, showing the post title and subtitle.';

  @override
  String get notificationSchedulesSave => 'Save';

  @override
  String get notificationSchedulesSaving => 'Saving reminder';

  @override
  String get notificationSchedulesDelete => 'Delete';

  @override
  String get notificationSchedulesDeleteTitle => 'Delete this reminder?';

  @override
  String get notificationSchedulesDeleteBody =>
      'It will stop sending. Posts that already went out are unchanged.';

  @override
  String get notificationSchedulesDeleting => 'Deleting reminder';

  @override
  String get notificationSchedulesTagLabel => 'Post tag';

  @override
  String get notificationSchedulesLocationLabel => 'Location';

  @override
  String get notificationSchedulesTimingLabel => 'When to send';

  @override
  String get notificationSchedulesTimingDayBefore => 'Day before';

  @override
  String get notificationSchedulesTimingMorningOf => 'Morning of';

  @override
  String get notificationSchedulesTimingHoursBefore => 'Hours before';

  @override
  String notificationSchedulesTimingDayBeforeAt(String time) {
    return 'Day before at $time';
  }

  @override
  String notificationSchedulesTimingMorningAt(String time) {
    return 'Morning of the event at $time';
  }

  @override
  String notificationSchedulesTimingHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours before the start',
      one: '1 hour before the start',
    );
    return '$_temp0';
  }

  @override
  String get notificationSchedulesClockLabel => 'Time (UK)';

  @override
  String get notificationSchedulesHoursLabel => 'Hours before the start';

  @override
  String get notificationSchedulesHoursInvalid =>
      'Enter a number from 1 to 48.';

  @override
  String notificationSchedulesAudience(String audience) {
    return 'Sends to $audience';
  }

  @override
  String notificationSchedulesNext(String title) {
    return 'Next: $title';
  }

  @override
  String notificationSchedulesSendsAt(String when) {
    return 'Sends $when';
  }

  @override
  String get notificationSchedulesMorningAfterStart =>
      'This post starts before the chosen time, so it will not be sent.';

  @override
  String get notificationSchedulesNoUpcoming =>
      'No upcoming post with this tag at this location.';

  @override
  String notificationSchedulesLastSent(String when) {
    return 'Last sent $when';
  }

  @override
  String notificationSchedulesLastError(String error) {
    return 'Last send failed: $error';
  }

  @override
  String get notificationSchedulesUnknownTag => 'Unknown tag';

  @override
  String get notificationSchedulesNotAllowed =>
      'Only area admins can manage scheduled notifications.';

  @override
  String get notificationSchedulesSaveFailed =>
      'Could not save that reminder. Try again.';

  @override
  String get notificationSchedulesLoadFailed =>
      'Could not load scheduled notifications';

  @override
  String get notificationSchedulesNeedTag =>
      'Add a post tag before creating a reminder.';

  @override
  String get notificationSchedulesNeedLocation =>
      'Add a location before creating a reminder.';

  @override
  String get notificationSchedulesTest => 'Send test to me';

  @override
  String get notificationSchedulesTestSending => 'Sending…';

  @override
  String get notificationSchedulesTestTitle => 'Send a test to this device?';

  @override
  String notificationSchedulesTestBody(String title) {
    return 'This sends “$title” only to this device. Nobody else is notified, and the reminder still counts as unsent.';
  }

  @override
  String get notificationSchedulesTestSent =>
      'Test sent — check for a notification on this device.';

  @override
  String get notificationSchedulesTestNoToken =>
      'No push token on this device. Turn notifications on under Personal → Settings → Push Notifications.';

  @override
  String get notificationSchedulesTestFailed =>
      'Could not send that test. Try again.';

  @override
  String get notificationSchedulesLoading => 'Loading reminders';

  @override
  String get notificationSchedulesLiveCheck => 'Send a live check to me';

  @override
  String get notificationSchedulesLiveCheckTitle => 'Live check';

  @override
  String notificationSchedulesLiveCheckNextTick(String when) {
    return 'The next automatic send is $when.';
  }

  @override
  String notificationSchedulesLiveCheckBody(String title) {
    return 'This waits for that automatic send, then delivers “$title” only to this account. Nobody else is notified, and the reminder still counts as unsent.';
  }

  @override
  String get notificationSchedulesLiveCheckNeedPost =>
      'Add a reminder with an upcoming post before sending a live check.';

  @override
  String notificationSchedulesLiveCheckPending(String when) {
    return 'Waiting for the automatic send at $when. Stay on this page or come back after that time.';
  }

  @override
  String notificationSchedulesLiveCheckSent(String when) {
    return 'Live check sent $when. Look for the notification on this device.';
  }

  @override
  String notificationSchedulesLiveCheckFailed(String error) {
    return 'Live check failed: $error';
  }

  @override
  String get notificationSchedulesLiveCheckQueueFailed =>
      'Could not queue that live check. Try again.';

  @override
  String get notificationSchedulesLiveCheckCancel => 'Cancel live check';

  @override
  String notificationSchedulesLiveCheckUses(String tag, String location) {
    return 'Uses the next post for $tag in $location.';
  }

  @override
  String get galleryClose => 'Close';

  @override
  String galleryPosition(int current, int total) {
    return '$current of $total';
  }

  @override
  String get galleryImageFailed => 'Could not load this photo';

  @override
  String get galleryVideoFailed => 'Could not play this video';

  @override
  String get galleryRetry => 'Try again';

  @override
  String get galleryPlay => 'Play';

  @override
  String get galleryPause => 'Pause';

  @override
  String get galleryLoop => 'Loop';

  @override
  String get galleryMediaUnsupported => 'This file cannot be shown';

  @override
  String get postTitleAddAttendees => 'Add who attended';

  @override
  String get postTitleAddAttendeesHint =>
      'Shuffles shortened names into the title. People who do not fit are shown as +N.';

  @override
  String get postTitleAddAttendeesNoNames => 'No names to add';

  @override
  String get postTitleAddAttendeesNeedTitle => 'Enter a title first';

  @override
  String get postTitleAddAttendeesTooLong =>
      'Title is already too long to add names';

  @override
  String get postPeriodParentSection => 'Related posts';

  @override
  String get postPeriodParentIntro =>
      'A period parent groups meeting posts for a term or season.';

  @override
  String get postPeriodParentTitle => 'Period parent';

  @override
  String get postPeriodParentSubtitle =>
      'Allow other posts to attach under this one';

  @override
  String get permalinkGoHome => 'Home';

  @override
  String get donationsTitle => 'Donations';

  @override
  String get donationsMenuSubtitle => 'Give by bank transfer';

  @override
  String get donationsOpen => 'How to give';

  @override
  String get donationsIntroTitle => 'Support CTRIM';

  @override
  String get donationsIntroBody =>
      'Gifts are made by bank transfer. Use the account details below.';

  @override
  String get donationsVerseTitle => 'Scripture';

  @override
  String get donationsVerseReference => 'Malachi 3:10 (NIV)';

  @override
  String get donationsVerseBody =>
      '“Bring the whole tithe into the storehouse, that there may be food in my house. Test me in this,” says the Lord Almighty, “and see if I will not throw open the floodgates of heaven and pour out so much blessing that there will not be room enough to store it.”';

  @override
  String get donationsBankTitle => 'Bank transfer';

  @override
  String get donationsBankSubtitle => 'Send a gift from your bank';

  @override
  String get donationsBankPending =>
      'Bank transfer details will be listed here.';

  @override
  String get donationsAccountName => 'Account name';

  @override
  String get donationsSortCode => 'Sort code';

  @override
  String get donationsAccountNumber => 'Account number';

  @override
  String get donationsReference => 'Payment reference';

  @override
  String get donationsCopy => 'Copy';

  @override
  String get donationsCopyAll => 'Copy bank details';

  @override
  String get donationsCopied => 'Copied';

  @override
  String get donationsNotesTitle => 'Notes';

  @override
  String get donationsNotesSubtitle => 'Before you send a gift';

  @override
  String get attendanceVisitNew => 'New';

  @override
  String get attendanceVisitReturning => 'Back again';

  @override
  String get loadProgressRetry => 'Retry';

  @override
  String get loadErrorOpenInBrowserBody =>
      'This page could not load in a browser built into another app (for example Messenger). Open it in Chrome, Safari, or another dedicated browser.';

  @override
  String get loadErrorOpenInBrowserButton => 'Open in browser';

  @override
  String get loadErrorSeeDetails => 'See technical details';

  @override
  String get loadErrorHideDetails => 'Hide technical details';

  @override
  String get loadErrorCopyDetails => 'Copy error details';

  @override
  String get loadErrorDetailsCopied => 'Error details copied';

  @override
  String get personalNotificationsPageTitle => 'Push Notifications';

  @override
  String get signedInPermalinkRequiredTitle => 'Sign in to continue';

  @override
  String get signedInPermalinkRequiredBody =>
      'This page is for signed-in members. Sign in or create an account, then open the link again.';

  @override
  String get signedInPermalinkSignIn => 'Sign in or create account';

  @override
  String get seasonProgrammesMenuTitle => 'Season programmes';

  @override
  String get seasonProgrammesMenuSubtitle =>
      'Quarterly services and the weekly fill';

  @override
  String get seasonProgrammesTitle => 'Season programmes';

  @override
  String get seasonProgrammesIntro =>
      'Set the default services for a location, then open a season. You can create the season post or attach one that already exists. Creating a season makes the season and service posts. Dated posts can be added now, or on the next morning fill.';

  @override
  String get seasonProgrammesEmptyTitle => 'No locations yet';

  @override
  String get seasonProgrammesEmptyBody =>
      'Add a location in Admin Tools before setting up seasons.';

  @override
  String get seasonProgrammesNotAllowed =>
      'Season programmes are for area admins.';

  @override
  String get seasonProgrammesLoading => 'Loading season programmes…';

  @override
  String get seasonProgrammesLoadFailed => 'Could not load season programmes';

  @override
  String get seasonProgrammesNotSetUp => 'Not set up';

  @override
  String seasonProgrammesServiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services',
      one: '1 service',
    );
    return '$_temp0';
  }

  @override
  String seasonProgrammesSeasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
      zero: 'No seasons',
    );
    return '$_temp0';
  }

  @override
  String get seasonProgrammesDefaults => 'Default services';

  @override
  String get seasonProgrammesEditDefaults => 'Edit defaults';

  @override
  String get seasonProgrammesNewSeason => 'New season';

  @override
  String get seasonProgrammesSeasons => 'Seasons';

  @override
  String get seasonProgrammesNoSeasons =>
      'No seasons yet. Create one to add the season and service posts.';

  @override
  String get seasonProgrammesNeedRoot =>
      'Choose the location\'s root post before starting a season.';

  @override
  String get seasonProgrammesMissingRootTitle => 'Location root needed';

  @override
  String get seasonProgrammesMissingRootBody =>
      'Pick the undated post that years sit under in Edit defaults. Create that post as a normal period parent first if it is not there yet.';

  @override
  String get seasonProgrammesRootPost => 'Location root post';

  @override
  String get seasonProgrammesRootHelp =>
      'The undated post that years sit under. Create that post, and each year, as normal posts first.';

  @override
  String get seasonProgrammesNoRootChoice => 'No period parent posts found';

  @override
  String get seasonProgrammesMissingRootChoiceTitle => 'No root posts yet';

  @override
  String get seasonProgrammesMissingRootChoiceBody =>
      'Create an undated period parent post for this location, then come back to choose it as the root.';

  @override
  String get seasonProgrammesServices => 'Services';

  @override
  String get seasonProgrammesAddService => 'Add service';

  @override
  String get seasonProgrammesNoServices =>
      'Add the services this location repeats, such as Sunday or midweek.';

  @override
  String get seasonProgrammesSave => 'Save';

  @override
  String get seasonProgrammesSaving => 'Saving…';

  @override
  String get seasonProgrammesSaveFailed => 'Could not save';

  @override
  String get seasonProgrammesSaved => 'Saved';

  @override
  String get seasonProgrammesPostTag => 'Post tag';

  @override
  String get seasonProgrammesDayTemplate => 'Day template';

  @override
  String get seasonProgrammesDays => 'Days';

  @override
  String get seasonProgrammesWeeksAhead => 'Weeks ahead';

  @override
  String seasonProgrammesWeeksValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get seasonProgrammesIncludeNext => 'Include in the next season';

  @override
  String get seasonProgrammesCreatingDates => 'Creating dates';

  @override
  String get seasonProgrammesEditService => 'Edit service';

  @override
  String get seasonProgrammesNewService => 'New service';

  @override
  String get seasonProgrammesChooseTag => 'Choose a post tag';

  @override
  String get seasonProgrammesChooseTemplate => 'Choose a day template';

  @override
  String get seasonProgrammesChooseDay => 'Choose at least one day';

  @override
  String get seasonProgrammesTagTaken =>
      'That post tag is already on this list';

  @override
  String get seasonProgrammesNoTemplates =>
      'No service templates for this location yet.';

  @override
  String get seasonProgrammesRemove => 'Remove';

  @override
  String get seasonProgrammesRemoveBlocked =>
      'This service already has a post. Turn it off to stop new dates.';

  @override
  String get seasonProgrammesDisableHelp =>
      'Turning a service off stops new dates. Posts already created stay.';

  @override
  String get seasonProgrammesSeasonTitle => 'Season title';

  @override
  String get seasonProgrammesYear => 'Year';

  @override
  String get seasonProgrammesNoYears =>
      'This root post has no year posts yet. Create an undated period parent under it, then come back.';

  @override
  String get seasonProgrammesMissingYearTitle => 'No year posts yet';

  @override
  String get seasonProgrammesMissingYearBody =>
      'Create an undated period parent under the location root for this year, then come back to start a season.';

  @override
  String get seasonProgrammesStart => 'Start';

  @override
  String get seasonProgrammesEnd => 'End';

  @override
  String get seasonProgrammesChooseDate => 'Choose a date';

  @override
  String get seasonProgrammesBadDates =>
      'The end date is before the start date.';

  @override
  String get seasonProgrammesOverlap =>
      'Those dates overlap another season at this location.';

  @override
  String get seasonProgrammesNeedService => 'Turn on at least one service.';

  @override
  String get seasonProgrammesNeedTitle => 'Give the season a title.';

  @override
  String get seasonProgrammesNeedYear =>
      'Choose the year this season sits under.';

  @override
  String get seasonProgrammesCreate => 'Create season';

  @override
  String get seasonProgrammesCreating => 'Creating the season…';

  @override
  String get seasonProgrammesCreateFailed => 'Could not create the season';

  @override
  String seasonProgrammesLastError(String message) {
    return 'Last fill problem: $message';
  }

  @override
  String get seasonProgrammesOpen => 'Open';

  @override
  String get seasonProgrammesContainerTemplate => 'Container template';

  @override
  String get seasonProgrammesContainerTemplateHelp =>
      'Optional. Overrides the template on the post tag. Leave this empty to use the tag\'s template, or the tag name when that is empty too.';

  @override
  String get seasonProgrammesTagDefault => 'Use the post tag\'s template';

  @override
  String get seasonProgrammesWinterHelp =>
      'A winter season can start in December of the previous year. The year post is only where this season is filed.';

  @override
  String get seasonProgrammesSeasonPost => 'Season post';

  @override
  String get seasonProgrammesCreatePost => 'Create new';

  @override
  String get seasonProgrammesAttachPost => 'Attach existing';

  @override
  String get seasonProgrammesNoSeasonChildren =>
      'This year has no undated period posts to attach. Create the season post, or add one under the year first.';

  @override
  String get seasonProgrammesNeedSeasonPost =>
      'Choose the season post to attach.';

  @override
  String get seasonProgrammesAttachRefusedMissing =>
      'That post could not be found.';

  @override
  String get seasonProgrammesAttachRefusedKind =>
      'Only an undated period post can be attached.';

  @override
  String get seasonProgrammesAttachRefusedParent =>
      'That post is not under the chosen year. Open it and set Related so it sits under that year, then try again.';

  @override
  String get seasonProgrammesAttachRefusedEventParent =>
      'That post is not under this season. Open it and set Related so it sits under the season post, then try again.';

  @override
  String get seasonProgrammesEventTypePost => 'Event-type post';

  @override
  String get seasonProgrammesNoEventTypes =>
      'No undated period posts under this season yet.';

  @override
  String get seasonProgrammesEventTypeKept =>
      'The current post is not in this list. It stays linked until you choose another or create a new one.';

  @override
  String get seasonProgrammesNeedEventType =>
      'Choose the event-type post to attach.';

  @override
  String get seasonProgrammesAttachKeepsChildren =>
      'Attaching leaves dates already on that post as they are.';

  @override
  String get seasonProgrammesTemplateFutureOnly =>
      'A new day template applies to dates created from now on. Dates already on the post stay.';

  @override
  String get seasonProgrammesEditSeason => 'Edit season';

  @override
  String get seasonProgrammesSaveSeason => 'Save season';

  @override
  String get seasonProgrammesSeasonMoved =>
      'Services stay linked to their current posts. Open a service to attach a post under this season.';

  @override
  String get seasonProgrammesKeepSeasonPost => 'Keep current';

  @override
  String seasonProgrammesFillNow(String weeks) {
    return 'Create the next $weeks now';
  }

  @override
  String get seasonProgrammesFillNowHelp =>
      'Dated posts use the same window as the morning fill, including today. A season that has not reached that window stays empty until it does. Leave this off to wait for the next morning.';

  @override
  String get seasonProgrammesFilling => 'Creating the dates…';

  @override
  String get seasonProgrammesFillFailed =>
      'The season was saved, but the dates could not be created. They can still appear on the next morning fill.';

  @override
  String get seasonProgrammesFillNowButton => 'Fill now';

  @override
  String get managePostTagsContainerTemplate => 'Container template';

  @override
  String get managePostTagsContainerTemplateHelp =>
      'Used when a season creates this tag\'s event-type post. Empty uses the tag name. A season service can override this.';

  @override
  String get managePostTagsContainerTemplateNone => 'None';

  @override
  String get surveysTitle => 'Surveys';

  @override
  String get surveysOpen => 'Open surveys';

  @override
  String get surveysReviewShared => 'Review shared surveys';

  @override
  String get surveysGroupManageHint =>
      'Ask this group for written answers and see who has replied. People answer from Personal.';

  @override
  String get surveysGroupReviewHint =>
      'When a survey is shared, Leaders can read the answers here.';

  @override
  String get surveysGroupMemberHint =>
      'Surveys assigned to you are on Personal.';

  @override
  String get surveysEmptyTitle => 'No surveys yet';

  @override
  String get surveysEmptyBody =>
      'Ask the group for written answers. Each person replies from Personal.';

  @override
  String get surveysNew => 'New survey';

  @override
  String get surveysEdit => 'Edit survey';

  @override
  String get surveysSave => 'Save survey';

  @override
  String get surveysSaving => 'Saving survey…';

  @override
  String get surveysSaveFailed => 'The survey could not be saved.';

  @override
  String get surveysDelete => 'Delete survey';

  @override
  String get surveysDeleteConfirmTitle => 'Delete this survey?';

  @override
  String get surveysDeleteConfirmBody =>
      'The questions and every reply will be removed.';

  @override
  String get surveysTitleLabel => 'Title';

  @override
  String get surveysDescriptionLabel => 'Description';

  @override
  String get surveysDescriptionHint =>
      'What this is about. You can leave this empty when the posts already say it.';

  @override
  String get surveysQuestionsTitle => 'Questions';

  @override
  String get surveysQuestionLabel => 'Question';

  @override
  String get surveysQuestionHint => 'Write the question';

  @override
  String get surveysAddQuestion => 'Add question';

  @override
  String get surveysRemoveQuestion => 'Remove question';

  @override
  String get surveysNeedTitle => 'Add a title.';

  @override
  String get surveysNeedQuestion => 'Add at least one question.';

  @override
  String get surveysNeedOptions =>
      'Choice and ranking questions need at least two options, each with a label.';

  @override
  String get surveysQuestionTypeLabel => 'Answer type';

  @override
  String get surveysTypeShortText => 'Short text';

  @override
  String get surveysTypeLongText => 'Longer answer';

  @override
  String get surveysTypeSingleChoice => 'Choose one';

  @override
  String get surveysTypeMultiChoice => 'Choose several';

  @override
  String get surveysTypeRanking => 'Rank these';

  @override
  String get surveysOptionLabel => 'Option';

  @override
  String get surveysOptionHint => 'Write the option';

  @override
  String get surveysAddOption => 'Add option';

  @override
  String get surveysRemoveOption => 'Remove option';

  @override
  String get surveysRankingHint => 'Drag to put these in your order.';

  @override
  String get surveysNeedRequiredQuestion =>
      'Keep at least one question required.';

  @override
  String get surveysQuestionRequired => 'Required';

  @override
  String get surveysQuestionOptional => 'Optional';

  @override
  String get surveysAllowResubmitTitle => 'Let people submit again';

  @override
  String get surveysAllowResubmitOnDetail =>
      'People who already submitted can edit their answers and submit again.';

  @override
  String get surveysAllowResubmitOffDetail => 'Submitted answers stay locked.';

  @override
  String get surveysUnlockPromptTitle => 'Unlock submissions?';

  @override
  String get surveysUnlockPromptBody =>
      'People who already submitted can edit their answers and will need to submit again. Leave them as they are to keep the switch on this page.';

  @override
  String get surveysUnlockPromptUnlock => 'Unlock submissions';

  @override
  String get surveysUnlockPromptLeave => 'Leave them as they are';

  @override
  String get surveysPeopleTitle => 'People';

  @override
  String surveysPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
      zero: 'No one selected',
    );
    return '$_temp0';
  }

  @override
  String get surveysChangePeople => 'Change people';

  @override
  String get surveysPostsTitle => 'Posts';

  @override
  String get surveysPostsHint => 'Optional. A post tag helps you find them.';

  @override
  String get surveysChoosePosts => 'Choose posts';

  @override
  String get surveysNoPosts => 'No posts attached';

  @override
  String get surveysDueTitle => 'Due date';

  @override
  String get surveysDueNone => 'No due date';

  @override
  String surveysDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get surveysDueLate => 'People can still reply after this date.';

  @override
  String get surveysChooseDate => 'Choose a date';

  @override
  String get surveysClearDate => 'Clear date';

  @override
  String get surveysPastDue => 'Past due';

  @override
  String get surveysShareTitle => 'Share answers';

  @override
  String get surveysSharedChip => 'Shared';

  @override
  String get surveysShareOffDetail =>
      'The group\'s leaders can read the answers. Other Leaders cannot.';

  @override
  String get surveysShareOnDetail =>
      'The group\'s leaders can read the answers, and so can every Leader.';

  @override
  String get surveysShareRespondentOff =>
      'The leaders of this cell group can read your answers.';

  @override
  String get surveysShareRespondentOn =>
      'The leaders of this cell group can read your answers, and so can every Leader.';

  @override
  String get surveysShareWithMembersTitle => 'Members can read submissions';

  @override
  String get surveysShareWithMembersOffDetail =>
      'People on this survey cannot read each other\'s answers.';

  @override
  String get surveysShareWithMembersOnDetail =>
      'After someone submits, they can read other people\'s submitted answers. Drafts stay private.';

  @override
  String get surveysShareWithMembersRespondentOff =>
      'Other people on this survey cannot read your answers.';

  @override
  String get surveysShareWithMembersRespondentOn =>
      'After you submit, you can read other people\'s submitted answers. Other people who have submitted can also read yours.';

  @override
  String get surveysShareWithMembersChip => 'Members';

  @override
  String get surveysPeerSubmissionsTitle => 'Submitted answers';

  @override
  String get surveysPeerSubmissionsEmpty => 'No one else has submitted yet.';

  @override
  String get surveysPeerSubmissionsNeedSubmit =>
      'Submit first to read other people\'s answers.';

  @override
  String get surveysPrivateToLeaders =>
      'Answers stay with the group\'s leaders. Turn on sharing to read them.';

  @override
  String surveysSubmittedCount(int submitted, int total) {
    return '$submitted of $total submitted';
  }

  @override
  String get surveysWaitingForAccount => 'Waiting for an account';

  @override
  String get surveysNotStarted => 'Not started';

  @override
  String get surveysStarted => 'Started';

  @override
  String get surveysSubmitted => 'Submitted';

  @override
  String get surveysReviewTitle => 'Replies';

  @override
  String get surveysNoAnswer => 'No answer';

  @override
  String get surveysYourSurveys => 'Your surveys';

  @override
  String get surveysYourSurveysSubtitle => 'Questions asked of you';

  @override
  String get surveysPersonalHomeSubtitle => 'Answer, and the surveys you run';

  @override
  String get surveysAssignedTitle => 'To answer';

  @override
  String get surveysManagedTitle => 'Surveys you run';

  @override
  String get surveysSharedReviewTitle => 'Shared with Leaders';

  @override
  String get surveysPersonalEmptyManageBody =>
      'Ask a cell group for written answers. People reply from Personal.';

  @override
  String get surveysChooseGroup => 'Choose a cell group';

  @override
  String get surveysChooseGroupSearch => 'Search groups';

  @override
  String get surveysChooseGroupHint => 'Pick the group this survey belongs to.';

  @override
  String get surveysNoGroupsMatch => 'No groups match';

  @override
  String get surveysInboxEmptyTitle => 'Nothing to answer';

  @override
  String get surveysInboxEmptyBody =>
      'When a cell group asks you for written answers, they show up here.';

  @override
  String get surveysDraft => 'Draft';

  @override
  String get surveysSaveDraft => 'Save draft';

  @override
  String get surveysDraftSaved => 'Draft saved';

  @override
  String get surveysSubmit => 'Submit';

  @override
  String get surveysSubmitConfirmTitle => 'Submit your answers?';

  @override
  String get surveysSubmitConfirmBody =>
      'You won\'t be able to change them after this.';

  @override
  String get surveysSubmitConfirmBodyUnlocked =>
      'You can still edit and submit again while this survey is unlocked.';

  @override
  String get surveysSubmitEmptyIntro => 'These optional questions are empty.';

  @override
  String get surveysSubmitNeedRequired =>
      'Fill every required question before you submit.';

  @override
  String get surveysSubmittedLocked => 'Submitted. These answers are locked.';

  @override
  String get surveysResubmitBanner =>
      'This survey was updated. Check your answers and submit again.';

  @override
  String get surveysSubmittedCanEdit =>
      'Submitted. You can still edit and submit again.';

  @override
  String get surveysAnswerHint => 'Your answer';

  @override
  String get surveysLoading => 'Loading surveys…';

  @override
  String get surveysSelectPostsTitle => 'Choose posts';

  @override
  String get surveysSelectPostsSearch => 'Search posts';

  @override
  String get surveysAllTags => 'All tags';

  @override
  String get surveysNoPostsMatch => 'No posts match';

  @override
  String get surveysDone => 'Done';

  @override
  String get surveysPostsSelected => 'Selected';

  @override
  String get surveysAnswerFailed => 'Those answers could not be saved.';

  @override
  String get surveysRemovePost => 'Remove post';

  @override
  String get surveysUnknownPerson => 'Unknown person';

  @override
  String get surveysPostLimit => 'You can attach up to 12 posts.';

  @override
  String get surveysNotAssigned => 'This survey is not assigned to you.';

  @override
  String get surveysCannotOpen => 'This survey is not available.';

  @override
  String get surveysRemind => 'Remind people who have not submitted';

  @override
  String get surveysRemindConfirmTitle =>
      'Remind people who have not submitted?';

  @override
  String get surveysRemindConfirmBody =>
      'People who have not submitted get a notification. Placeholders and people without notifications cannot be reached.';

  @override
  String get surveysRemindSending => 'Sending reminders…';

  @override
  String get surveysRemindFailed => 'The reminder could not be sent.';

  @override
  String get surveysRemindNone =>
      'Everyone who can answer has already submitted.';

  @override
  String surveysRemindResult(int reached, int unreachable) {
    String _temp0 = intl.Intl.pluralLogic(
      reached,
      locale: localeName,
      other: '$reached people',
      one: '1 person',
      zero: 'nobody',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unreachable,
      locale: localeName,
      other: '$unreachable people could not be reached.',
      one: '1 person could not be reached.',
      zero: 'Everyone who still needs to answer could be reached.',
    );
    return 'Reminded $_temp0. $_temp1';
  }

  @override
  String get surveysPreview => 'Preview';

  @override
  String get surveysPreviewBanner =>
      'This is what people see when they answer. Preview does not save a draft or submit.';

  @override
  String get surveysViewAnswers => 'View answers';

  @override
  String get surveysNotStartedNoAnswers =>
      'This person has not started, so there are no answers to open.';

  @override
  String get surveysAnswersUnavailable => 'These answers are not available.';

  @override
  String get permalinkRoleDeniedTitle => 'You cannot open this page';

  @override
  String get permalinkCreatePostDenied =>
      'Only leaders can create posts from this link.';

  @override
  String get permalinkCopyLink => 'Copy link';

  @override
  String get permalinkLinkCopied => 'Link copied';

  @override
  String get permalinkEditPostDenied =>
      'Only the author or a contributor can edit this post.';

  @override
  String get editPostPageTitle => 'Edit post';

  @override
  String get createPostPageTitle => 'New post';

  @override
  String get createMeetingPageTitle => 'Add meeting';

  @override
  String get createPostLoading => 'Starting the new post…';

  @override
  String get createPostMissingTemplate =>
      'This link needs a template before a post can be created.';

  @override
  String get createPostTemplateMissing => 'This template could not be found.';

  @override
  String get createPostCellGroupMissing =>
      'This cell group could not be found.';

  @override
  String get createPostParentMissing => 'This parent post could not be found.';

  @override
  String get createPostLoadErrorTitle => 'Could not start this post';

  @override
  String get createMeetingGroupMissing => 'This cell group could not be found.';

  @override
  String get createMeetingSetupMissing =>
      'This group is not set up for meeting posts yet.';

  @override
  String get postDraftTabHeader => 'Header';

  @override
  String get postDraftTabInfo => 'Info';

  @override
  String get postDraftTabSchedule => 'Schedule';

  @override
  String get postDraftTabMedia => 'Media';

  @override
  String get postDraftEdit => 'Edit';

  @override
  String get postDraftSaveNew => 'Save New Post';

  @override
  String get postDraftEditSheetTitle => 'Edit draft';

  @override
  String get postDraftEditSheetSubtitle =>
      'Update the write-up, schedule, and photos';

  @override
  String get postDraftUploadingTitle => 'Uploading Post';

  @override
  String get postDraftCreating => 'Creating post…';

  @override
  String get postDraftUploadFailed => 'Could not upload post';

  @override
  String get postDraftUpdatingInvolvement => 'Updating involvement…';

  @override
  String get postDraftSendingNotifications => 'Sending notifications…';

  @override
  String get postDraftBasics => 'Basics';

  @override
  String get postDraftTitleLabel => 'Title';

  @override
  String get postDraftTitleHint => 'Make it snappy!';

  @override
  String get postDraftSubtitleLabel => 'Subtitle';

  @override
  String get postDraftSubtitleHint => 'A short description of the post';

  @override
  String get postDraftTemplateSubtitles => 'Template subtitles';

  @override
  String get postDraftTemplateCover => 'Template cover';

  @override
  String get postDraftSelectSubtitle => 'Select a subtitle';

  @override
  String get postDraftRandom => 'Random';

  @override
  String get postDraftWhenWhereHint => 'Tap to set date, time, and location';

  @override
  String get postDraftNoDate => 'No date set';

  @override
  String get postDraftAllDay => 'All day';

  @override
  String get postDraftWhenWhereOnline => 'Online';

  @override
  String get postDraftSpeakers => 'Speakers';

  @override
  String get postDraftContributors => 'Contributors';

  @override
  String get postDraftNoContributors => 'No contributors added yet';

  @override
  String postDraftContributorCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contributors',
      one: '1 contributor',
    );
    return '$_temp0';
  }

  @override
  String get postDraftExpectedAttendees => 'Expected attendees';

  @override
  String get postDraftExpectedHelper => 'Usual people for this meeting.';

  @override
  String get postDraftNoneSet => 'None set yet';

  @override
  String postDraftExpectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expected',
      one: '1 expected',
    );
    return '$_temp0';
  }

  @override
  String get postDraftManageExpected => 'Manage expected attendees';

  @override
  String get postDraftFillFromCellGroup => 'Fill from cell group';

  @override
  String get postDraftFillingFromCellGroup => 'Filling from cell group…';

  @override
  String get postDraftWhoAttended => 'Who attended';

  @override
  String get postDraftWhoAttendedHelper => 'This date is already in the past.';

  @override
  String get postDraftNoneSelected => 'None selected yet';

  @override
  String postDraftAttendedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attended',
      one: '1 attended',
    );
    return '$_temp0';
  }

  @override
  String get postDraftSelectWhoAttended => 'Select who attended';

  @override
  String get postDraftMoreCreateSubtitle => 'Related posts and notify';

  @override
  String get postDraftMoreTemplateSubtitle => 'Related posts';

  @override
  String get postDraftParentLinked => 'Parent post';

  @override
  String get postDraftNotifyBroadcast => 'Notify broadcast';

  @override
  String get postDraftNotifyChooseAudience =>
      'Choose a location audience below';

  @override
  String postDraftWillNotify(String audience) {
    return 'Will notify: $audience';
  }

  @override
  String postDraftAllLocationUpdates(String location) {
    return 'People opted into All $location updates';
  }

  @override
  String get postDraftNotifyScheduled => 'Notify scheduled members';

  @override
  String get viewPostBodyContent => 'Post Content';

  @override
  String get personalDevotionalsSectionTitle => 'Devotionals';

  @override
  String get devotionalsTitle => 'Devotionals';

  @override
  String get devotionalsTabOverview => 'Overview';

  @override
  String get devotionalsTabJournal => 'Journal';

  @override
  String get devotionalsOverviewLoading => 'Loading devotionals…';

  @override
  String get devotionalsOverviewGuestTitle => 'Read one chapter a day';

  @override
  String get devotionalsOverviewGuestBody =>
      'The church reads one Bible chapter together each day. Sign in to keep a private journal for today\'s chapter.';

  @override
  String get devotionalsOverviewSignIn => 'Sign in to write';

  @override
  String get devotionalsOverviewTodayStatus => 'Today';

  @override
  String get devotionalsOverviewOpenJournal => 'Open journal';

  @override
  String get devotionalsOverviewTeaching => 'About daily devotionals';

  @override
  String get devotionalsJournalSignInTitle => 'Sign in to write';

  @override
  String get devotionalsJournalSignInBody =>
      'The journal is for signed-in members. Sign in or create an account to write today\'s notes.';

  @override
  String get devotionalsHomeSubtitle => 'Today\'s chapter and your notes';

  @override
  String get devotionalsLoading => 'Loading your journal…';

  @override
  String get devotionalsOptInTitle => 'Keep a journal here';

  @override
  String get devotionalsOptInBody =>
      'The church reads one chapter a day. Start a journal to write notes for today\'s chapter. Your notes stay private.';

  @override
  String get devotionalsOptInAction => 'Start my journal';

  @override
  String get devotionalsNeedGroupTitle => 'Join a cell group to begin';

  @override
  String get devotionalsNeedGroupBody =>
      'A signed-in member starts the journal from a cell group. A Leader, and a listed cell-group leader, can start without a group. After you begin, you can keep writing even if you later leave every group.';

  @override
  String get devotionalsPlanMissingTitle => 'The reading plan has not started';

  @override
  String get devotionalsPlanMissingBody =>
      'An area admin sets the first book, chapter, and date. After that the chapter moves on each London day.';

  @override
  String devotionalsPlanStartsOn(String date) {
    return 'The reading plan starts on $date.';
  }

  @override
  String get devotionalsChapterNotReady =>
      'Today\'s chapter is not written yet.';

  @override
  String get devotionalsChapterNotReadyDay =>
      'This day\'s chapter is not written yet.';

  @override
  String devotionalsReadChapter(String chapter) {
    return 'Read $chapter';
  }

  @override
  String get devotionalsBibleGateway => 'Bible Gateway';

  @override
  String get devotionalsReadFailed => 'Could not open that chapter.';

  @override
  String get devotionalsJournalTitle => 'Your notes';

  @override
  String get devotionalsImageHint =>
      'You can insert an image using the insert image button in the toolbar.';

  @override
  String get devotionalsSharePdfTooltip => 'Share PDF';

  @override
  String get devotionalsSharePdfConfirmTitle => 'Share these notes?';

  @override
  String get devotionalsSharePdfConfirmBody =>
      'This file holds your private notes. Sharing it takes those notes outside the app.';

  @override
  String get devotionalsSharePdfConfirmAction => 'Share PDF';

  @override
  String get surveysSharePdfTooltip => 'Share PDF';

  @override
  String get surveysSharePdfConfirmTitle => 'Share these answers?';

  @override
  String get surveysSharePdfConfirmBody =>
      'This file holds your private answers. Sharing it takes those answers outside the app.';

  @override
  String get surveysSharePdfConfirmAction => 'Share PDF';

  @override
  String get devotionalsSaveDraft => 'Save draft';

  @override
  String get devotionalsSavingDraft => 'Saving draft…';

  @override
  String get devotionalsSubmitting => 'Submitting…';

  @override
  String get devotionalsSubmit => 'Submit';

  @override
  String get devotionalsSubmitConfirmTitle => 'Submit this day?';

  @override
  String get devotionalsSubmitConfirmBody =>
      'After you submit, you cannot edit this day\'s notes.';

  @override
  String get devotionalsSubmitted => 'Submitted';

  @override
  String get devotionalsDraft => 'Draft';

  @override
  String get devotionalsNotStarted => 'Not started';

  @override
  String get devotionalsRecentDays => 'Recent days';

  @override
  String get devotionalsShowMoreDays => 'Show more days';

  @override
  String get devotionalsShowFewerDays => 'Show fewer days';

  @override
  String get devotionalsToday => 'Today';

  @override
  String get devotionalsOutsideWindow =>
      'That day is outside the late-log week.';

  @override
  String get devotionalsDraftSaved => 'Draft saved';

  @override
  String get devotionalsSubmittedSnack => 'Journal submitted';

  @override
  String get devotionalsManageTitle => 'Manage devotionals';

  @override
  String get devotionalsManageSubtitle => 'Reading plan and who has submitted';

  @override
  String get devotionalsManageLoading => 'Loading devotionals admin…';

  @override
  String get devotionalsManageDenied =>
      'Only an area admin can manage devotionals.';

  @override
  String get devotionalsPlanTitle => 'Reading plan';

  @override
  String get devotionalsSetPlan => 'Set the reading plan';

  @override
  String get devotionalsRebasePlan => 'Set today\'s chapter';

  @override
  String get devotionalsWriteToday => 'Write today\'s chapter';

  @override
  String get devotionalsPlanBook => 'Book';

  @override
  String get devotionalsPlanChapter => 'Chapter';

  @override
  String get devotionalsPlanStartDate => 'Start date';

  @override
  String get devotionalsPlanSaved => 'Reading plan saved';

  @override
  String get devotionalsPlanHelpStart =>
      'Choose the first chapter and the London date it begins. Each later day is the next chapter.';

  @override
  String get devotionalsPlanHelpRebase =>
      'Today and later days follow this chapter. Past days keep the chapter already stored.';

  @override
  String get devotionalsUnavailableTitle => 'Journal unavailable';

  @override
  String get devotionalsUnavailableBody =>
      'Guests and placeholder profiles cannot keep a journal.';

  @override
  String get devotionalsReviewTitle => 'Who has submitted';

  @override
  String get devotionalsReviewSubtitle =>
      'Recent journal days for people you look after';

  @override
  String get devotionalsReviewOpen => 'See who has submitted';

  @override
  String get devotionalsReviewOpenGroup => 'Open this group';

  @override
  String get devotionalsReviewHint =>
      'Submitted or not submitted, for today and the previous seven days. Notes stay private.';

  @override
  String get devotionalsReviewNotesHint =>
      'Tap a started day to read that person\'s notes.';

  @override
  String get devotionalsReviewEmpty => 'No one to show here yet.';

  @override
  String get devotionalsReviewLoading => 'Loading journal days…';

  @override
  String get devotionalsReviewPeople => 'People';

  @override
  String get devotionalsUnknownPerson => 'Unknown person';

  @override
  String get devotionalsOpenNotesTitle => 'Open these notes?';

  @override
  String get devotionalsOpenNotesBody =>
      'You will see the whole journal for this day, including Personal Application.';

  @override
  String get devotionalsOpenNotesAction => 'Open notes';

  @override
  String devotionalsNotesTitle(String name) {
    return '$name\'s notes';
  }

  @override
  String get devotionalsNotesLoading => 'Loading notes…';

  @override
  String get devotionalsNotesMissing => 'No notes for this day';

  @override
  String get devotionalsNotesMissingBody =>
      'This person has not saved notes for that day.';

  @override
  String get devotionalsNotesDenied => 'You cannot open these notes';

  @override
  String get devotionalsNotesDeniedBody =>
      'Leaders see submitted or not submitted. Listed leaders of this person\'s current cell groups, and area admins, can open the notes.';

  @override
  String get devotionalsGroupLeadersHint =>
      'See who has submitted this week. You can open notes after a prompt.';

  @override
  String get devotionalsGroupProgressHint =>
      'See who has submitted this week. Notes stay with listed leaders of this group.';

  @override
  String get devotionalsReminderTitle => 'Daily reminder';

  @override
  String get devotionalsReminderOff => 'Off';

  @override
  String devotionalsReminderOn(String time) {
    return 'On at $time';
  }

  @override
  String get devotionalsReminderHelp =>
      'We\'ll remind you at this London time unless you\'ve already submitted today. The notice never includes your notes. Turn on notifications for this device in Settings if you want the reminder.';

  @override
  String devotionalsReminderTime(String time) {
    return 'Remind me at $time';
  }

  @override
  String get userProfileDevotionalsOpenNotes =>
      'Tap a started day to read the notes.';

  @override
  String get templateEditorTabAbout => 'About';

  @override
  String get templateEditorSave => 'Save';

  @override
  String get templateEditorEdit => 'Edit';

  @override
  String get templateEditorHistory => 'Change history';

  @override
  String get templateEditSheetTitle => 'Edit template';

  @override
  String get templateEditSheetSubtitle =>
      'Update the write-up, schedule, and photos';

  @override
  String get templateEditAboutSubtitle => 'Update the template write-up';

  @override
  String get templateSetupTitle => 'Template setup';

  @override
  String get templateSetupSubtitle =>
      'Category, broadcast, subtitles, and usual days';

  @override
  String get templateSetupCategory => 'Category';

  @override
  String get templateSetupCategoryHelper =>
      'Groups this template under Services or Cell Groups.';

  @override
  String get templateSetupBroadcast => 'Default broadcast audience';

  @override
  String get templateSetupBroadcastHelper =>
      'Pre-fills who receives a broadcast on new posts.';

  @override
  String templateSetupBroadcastOn(String audience) {
    return 'New posts default to notifying $audience';
  }

  @override
  String get templateSetupBroadcastOff =>
      'Organisers choose the audience when publishing';

  @override
  String get templateSetupSubtitles => 'Template subtitles';

  @override
  String get templateSetupSubtitlesHelper =>
      'Choices offered when creating a post from this template.';

  @override
  String get templateSetupSubtitlesEmpty => 'No subtitles added yet';

  @override
  String get templateSetupAddSubtitle => 'Add subtitle';

  @override
  String get templateSetupDays => 'Default days of week';

  @override
  String get templateSetupDaysHelper =>
      'Usual days for this template. Bulk create uses these.';

  @override
  String templateCategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count templates',
      one: '1 template',
      zero: 'No templates',
    );
    return '$_temp0';
  }

  @override
  String get templateCategoryServicesHelper =>
      'Sunday services and similar programmes';

  @override
  String get templateCategoryCellGroupsHelper => 'Cell group meetings';

  @override
  String get bulkCreateTitle => 'Bulk Create Posts';

  @override
  String bulkCreateCreating(int created, int total) {
    return 'Creating $created of $total posts…';
  }

  @override
  String get bulkCreateRefreshing => 'Refreshing template…';

  @override
  String bulkCreateFab(int count) {
    return 'Create $count Posts';
  }

  @override
  String bulkCreateSuccess(int count) {
    return '$count posts created successfully';
  }

  @override
  String bulkCreateError(String error) {
    return 'Error creating posts: $error';
  }

  @override
  String get bulkCreateTemplateHelper =>
      'Covers come from this template’s pool.';

  @override
  String get bulkCreateTemplateHelperNoCovers =>
      'No cover pool on this template.';

  @override
  String get bulkCreateApplyScheduleAll => 'Apply schedule to all';

  @override
  String get bulkCreateApplyExpectedAll => 'Apply expected to all';

  @override
  String get bulkCreateRelationTitle => 'Post relationship';

  @override
  String get bulkCreateRelationHelper =>
      'New posts sit under this post, or beside it when it already has a parent.';

  @override
  String get bulkCreateRelationChild => 'Children of this post';

  @override
  String get bulkCreateRelationSibling => 'Siblings of this post';

  @override
  String get bulkCreateDaysTitle => 'Days of week';

  @override
  String get bulkCreateDaysHelperEmpty => 'Choose one or more days.';

  @override
  String get bulkCreateDaysHelper => 'A post on each selected day, every week.';

  @override
  String bulkCreateWeeksTitle(int weeks, int posts) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks weeks',
      one: '1 week',
    );
    String _temp1 = intl.Intl.pluralLogic(
      posts,
      locale: localeName,
      other: '$posts posts',
      one: '1 post',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String bulkCreateWeeksHelper(int maxPosts, int maxWeeks, int dayCount) {
    return 'Up to $maxPosts posts at a time, so $maxWeeks weeks at most with $dayCount days.';
  }

  @override
  String bulkCreateWeeksSlider(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get bulkCreateChooseDays =>
      'Choose at least one day of the week to preview posts.';

  @override
  String get bulkCreateNoDates => 'No upcoming dates found.';

  @override
  String get bulkCreateCover => 'Cover';

  @override
  String get bulkCreateSubtitle => 'Subtitle';

  @override
  String get bulkCreateRandomiseCover => 'Randomise cover';

  @override
  String get bulkCreateRandomiseSubtitle => 'Randomise subtitle';

  @override
  String get bulkCreateNoSchedule => 'No schedule';

  @override
  String get bulkCreateSchedulePreset => 'Schedule preset';

  @override
  String get bulkCreateNoExpected => 'No expected list';

  @override
  String get bulkCreateExpectedAttendance => 'Expected attendance';

  @override
  String get bulkCreatePresetPickerTitle => 'Schedule preset';

  @override
  String get bulkCreatePresetPickerSubtitle => 'Running order for this date';

  @override
  String get bulkCreateExpectedPickerTitle => 'Expected attendance preset';

  @override
  String get bulkCreateExpectedPickerSubtitle =>
      'Expected members for this date';

  @override
  String get bulkCreateApplyScheduleTitle => 'Apply to all';

  @override
  String get bulkCreateApplyScheduleSubtitle =>
      'Use this running order on every date';

  @override
  String get bulkCreateApplyExpectedTitle => 'Apply to all';

  @override
  String get bulkCreateApplyExpectedSubtitle =>
      'Use this expected-member list on every date';

  @override
  String get weekdayMonday => 'Monday';

  @override
  String get weekdayTuesday => 'Tuesday';

  @override
  String get weekdayWednesday => 'Wednesday';

  @override
  String get weekdayThursday => 'Thursday';

  @override
  String get weekdayFriday => 'Friday';

  @override
  String get weekdaySaturday => 'Saturday';

  @override
  String get weekdaySunday => 'Sunday';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String everyWeekday(String day) {
    return 'Every $day';
  }

  @override
  String everyWeekdaysJoin(String leading, String last) {
    return '$leading & $last';
  }

  @override
  String get everyDay => 'Every day';

  @override
  String get postDraftParentMissing => 'Parent post';

  @override
  String get postSaveReviewTitle => 'Ready to save?';

  @override
  String get postSaveReviewOptionalSection => 'Still optional';

  @override
  String get postSaveReviewNotificationsSection => 'Notifications';

  @override
  String postSaveReviewLookingGood(int count) {
    return 'LOOKING GOOD · $count';
  }

  @override
  String get postSaveReviewGoBack => 'Go back';

  @override
  String get postSaveReviewSave => 'Save post';

  @override
  String get postSaveReviewAllGood =>
      'All common fields look good — review and save when ready';

  @override
  String postSaveReviewOptionalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count optional items not set',
      one: '1 optional item not set',
    );
    return '$_temp0';
  }

  @override
  String get postSaveReviewTitleRow => 'Title';

  @override
  String get postSaveReviewSubtitleRow => 'Subtitle';

  @override
  String get postSaveReviewLocation => 'Location';

  @override
  String get postSaveReviewEventDate => 'Event date';

  @override
  String get postSaveReviewNoDate =>
      'No date set — tap to choose date and time';

  @override
  String postSaveReviewAllDayWhen(String when) {
    return '$when (all day)';
  }

  @override
  String get postSaveReviewSchedule => 'Schedule';

  @override
  String get postSaveReviewNoRoles => 'No schedule roles yet';

  @override
  String postSaveReviewRolesUnassigned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count roles, none assigned yet',
      one: '1 role, none assigned yet',
    );
    return '$_temp0';
  }

  @override
  String postSaveReviewRolesAssigned(int roles, int assigned) {
    String _temp0 = intl.Intl.pluralLogic(
      roles,
      locale: localeName,
      other: '$roles roles',
      one: '1 role',
    );
    return '$_temp0, $assigned assigned';
  }

  @override
  String get postSaveReviewCover => 'Cover image';

  @override
  String get postSaveReviewNoCover => 'No key graphic set';

  @override
  String get postSaveReviewCoverSet => 'Key graphic set';

  @override
  String get postSaveReviewSpeakers => 'Speakers';

  @override
  String get postSaveReviewLeadSpeaker => 'Lead speaker';

  @override
  String get postSaveReviewNotSet => 'Not set';

  @override
  String get postSaveReviewSet => 'Set';

  @override
  String get postSaveReviewPostTags => 'Post tags';

  @override
  String get postSaveReviewNoneSelected => 'None selected';

  @override
  String postSaveReviewCountSelected(int count) {
    return '$count selected';
  }

  @override
  String get postSaveReviewCellGroups => 'Cell groups';

  @override
  String get postSaveReviewNoneLinked => 'None linked';

  @override
  String postSaveReviewCountLinked(int count) {
    return '$count linked';
  }

  @override
  String get postSaveReviewWhoAttended => 'Who attended';

  @override
  String postSaveReviewAttendedCount(int count) {
    return '$count attended';
  }

  @override
  String get postSaveReviewExpected => 'Expected attendees';

  @override
  String get postSaveReviewNoneSet => 'None set';

  @override
  String postSaveReviewExpectedCount(int count) {
    return '$count expected';
  }

  @override
  String get postSaveReviewContributors => 'Contributors';

  @override
  String get postSaveReviewOnlyYou => 'Only you can edit this post';

  @override
  String postSaveReviewContributorCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contributors',
      one: '1 contributor',
    );
    return '$_temp0';
  }

  @override
  String get postSaveReviewMedia => 'Media gallery';

  @override
  String get postSaveReviewNoMedia => 'No photos or videos';

  @override
  String postSaveReviewMediaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get postSaveReviewBroadcast => 'Broadcast notify';

  @override
  String get postSaveReviewBroadcastOff => 'Off — no push on save';

  @override
  String get postSaveReviewBroadcastNoAudience =>
      'On, but no audience — add notifiable tags';

  @override
  String postSaveReviewWillNotify(String audience) {
    return 'Will notify: $audience';
  }

  @override
  String get postSaveReviewScheduled => 'Scheduled notify';

  @override
  String get postSaveReviewOff => 'Off';

  @override
  String get postSaveReviewScheduledNoAssignees =>
      'On, but no one is assigned on the schedule';

  @override
  String get postSaveReviewScheduledWillNotify =>
      'Will notify people assigned to schedule roles';

  @override
  String get schedulePresetNoTypicalStart => 'No typical start';

  @override
  String schedulePresetRoleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count roles',
      one: '1 role',
    );
    return '$_temp0';
  }

  @override
  String schedulePresetPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get schedulePresetPickerTitle => 'Schedule preset';

  @override
  String get schedulePresetPickerSubtitle =>
      'Choose which running order to apply';

  @override
  String get schedulePresetPickerCreateSubtitle =>
      'Choose the running order for this post';

  @override
  String get schedulePresetPickerEditSubtitle =>
      'Edit a different running order on this template';

  @override
  String get expectedPresetNoPeople => 'No expected people';

  @override
  String expectedPresetPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expected',
      one: '1 expected',
    );
    return '$_temp0';
  }

  @override
  String get expectedPresetPickerTitle => 'Expected attendance preset';

  @override
  String get expectedPresetPickerSubtitle =>
      'Choose which expected-member list to apply';

  @override
  String get expectedPresetPickerCreateSubtitle =>
      'Choose the expected-member list for this post';

  @override
  String get expectedPresetPickerEditSubtitle =>
      'Edit a different expected-member list on this template';

  @override
  String get templateCategoryServices => 'Services';

  @override
  String get templateCategoryCellGroups => 'Cell Groups';

  @override
  String get templatePickerTitle => 'Choose Template';

  @override
  String get templatePickerSearch => 'Search templates...';

  @override
  String get templatePickerAllLocations => 'All';

  @override
  String get templatePickerDenied =>
      'Only leaders can create posts from templates.';

  @override
  String get templatePickerLoadError => 'Could not load templates';

  @override
  String get templatePickerCheckingCache => 'Checking local cache…';

  @override
  String get templatePickerEmptyTitle => 'No templates found';

  @override
  String get templatePickerEmptySearch =>
      'Try adjusting your search or filters';

  @override
  String get templatePickerEmptyNone => 'No templates available at the moment';

  @override
  String get templatePickerClearFilters => 'Clear Filters';

  @override
  String templatePickerNoCategory(String category) {
    return 'No $category templates.';
  }

  @override
  String get templatePickerBlankBadge => 'BLANK';

  @override
  String get templatePickerBlankTitle => 'Blank Template';

  @override
  String get templatePickerBlankDescription =>
      'A clean slate. Edit to your heart\'s content!';

  @override
  String get templatePickerBulkCreate => 'Bulk Create';

  @override
  String get templatePickerStartBlank => 'Start from Blank';

  @override
  String get templatePickerUse => 'Use Template';

  @override
  String get templatePickerAllDay => 'All Day';

  @override
  String get templatePickerOnline => 'Online';

  @override
  String templatePickerSchedulePresetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schedule presets',
      one: '1 schedule preset',
    );
    return '$_temp0';
  }

  @override
  String templatePickerExpectedPresetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expected presets',
      one: '1 expected preset',
    );
    return '$_temp0';
  }

  @override
  String get templatesPageTitle => 'Post Templates';

  @override
  String get templatesNew => 'New template';

  @override
  String get templatesDenied => 'Only leaders can manage post templates.';

  @override
  String get templatesEmptyTitle => 'No templates yet';

  @override
  String get templatesEmptyBody => 'Create a new template to get started.';

  @override
  String templatesNoCategoryYet(String category) {
    return 'No $category templates yet.';
  }

  @override
  String templatesAddCategory(String category) {
    return 'Add $category template';
  }

  @override
  String get templatesActions => 'Template actions';

  @override
  String get templatesEdit => 'Edit';

  @override
  String get templatesDuplicate => 'Duplicate';

  @override
  String get templatesCreatingTitle => 'Creating template';

  @override
  String get templatesCreatingMessage => 'Creating template…';

  @override
  String get templatesCreateFailed => 'Could not create template';

  @override
  String get templatesSavingLocal => 'Saving local copy…';

  @override
  String get templatesDuplicateTitle => 'Duplicate template';

  @override
  String templatesDuplicateBody(String title) {
    return 'Create a copy of \"$title\"?';
  }

  @override
  String get templatesDuplicatingTitle => 'Duplicating template';

  @override
  String get templatesDuplicatingMessage => 'Duplicating template…';

  @override
  String get templatesDuplicateFailed => 'Could not duplicate template';

  @override
  String templatesCopyOf(String title) {
    return 'Copy of $title';
  }

  @override
  String get templatesTitleLabel => 'Title';

  @override
  String get templatesTitleHint => 'e.g. Sunday Service';

  @override
  String get templatesTitleRequired => 'Enter a title';

  @override
  String get templatesDescriptionLabel => 'Description (optional)';

  @override
  String get templatesDescriptionHint => 'What this template is for';

  @override
  String get templatesCategoryLabel => 'Category';

  @override
  String get templatesCreateAction => 'Create';

  @override
  String get templatesDefaultDescription => 'New post template';

  @override
  String get templateEditorDenied => 'Only leaders can edit post templates.';

  @override
  String get templateEditorDelete => 'Delete';

  @override
  String get templateEditorRename => 'Rename';

  @override
  String get templatePresetDuplicate => 'Duplicate schedule preset';

  @override
  String get templatePresetActions => 'Schedule preset actions';

  @override
  String get templatePresetAddEmpty => 'Add empty preset';

  @override
  String get templatePresetSwitch => 'Switch preset';

  @override
  String templatePresetDefaultName(int number) {
    return 'Schedule $number';
  }

  @override
  String get templatePresetRenameTitle => 'Rename schedule preset';

  @override
  String get templatePresetDeleteTitle => 'Delete schedule preset?';

  @override
  String templatePresetDeleteBody(String name) {
    return '“$name” will be removed from this template. This does not change existing posts.';
  }

  @override
  String get templateExpectedDuplicate => 'Duplicate expected preset';

  @override
  String get templateExpectedActions => 'Expected attendance preset actions';

  @override
  String templateExpectedDefaultName(int number) {
    return 'Expected $number';
  }

  @override
  String get templateExpectedRenameTitle => 'Rename expected preset';

  @override
  String get templateExpectedDeleteTitle =>
      'Delete expected attendance preset?';

  @override
  String templateExpectedDeleteBody(String name) {
    return '“$name” will be removed from this template. This does not change existing posts.';
  }

  @override
  String get templatePresetNameLabel => 'Name';

  @override
  String get templatePresetNameHint => 'e.g. Team A';

  @override
  String get templatePresetNameRequired => 'Enter a name';

  @override
  String get templateSubtitleAddTitle => 'Add Subtitle';

  @override
  String get templateSubtitleEditTitle => 'Edit Subtitle';

  @override
  String get templateSubtitleDeleteTitle => 'Delete Subtitle';

  @override
  String get templateSubtitleFieldLabel => 'Subtitle text';

  @override
  String get templateSubtitleFieldHint => 'Enter subtitle text...';

  @override
  String get templateSubtitleAddAction => 'Add';

  @override
  String templateSubtitleDeleteBody(String subtitle) {
    return 'Are you sure you want to delete \"$subtitle\"?';
  }

  @override
  String get templateCoverPoolTitle => 'Cover Image Pool';

  @override
  String get templateCoverPoolHelper =>
      'Add cover images that are randomly or manually picked as the post key graphic when creating posts (including bulk create). URLs are tested first; Google Drive share links are converted automatically.';

  @override
  String get templateCoverPoolEmpty => 'No cover images added yet';

  @override
  String get templateCoverPoolAdd => 'Add Cover Image';

  @override
  String get templateCoverPoolVideo => 'Video';

  @override
  String get templateCoverPoolImage => 'Image';

  @override
  String get templateCoverPoolRemove => 'Remove';

  @override
  String get templateSavingTitle => 'Saving template';

  @override
  String get templateSavingPreparing => 'Preparing template…';

  @override
  String get templateSaveFailed => 'Could not save template';

  @override
  String get templateSavingCloud => 'Saving to cloud…';

  @override
  String get templateSavingLocal => 'Updating local copy…';
}
