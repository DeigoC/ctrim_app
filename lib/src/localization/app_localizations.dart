import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'localization/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The work in progress app for the CTRIM Church
  ///
  /// In en, this message translates to:
  /// **'CTRIM App'**
  String get appTitle;

  /// Title on the opening progress screen
  ///
  /// In en, this message translates to:
  /// **'CTRIM'**
  String get startupTitle;

  /// HTML splash status before the Flutter engine is ready. The web splash hardcodes the same English.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get startupPleaseWait;

  /// HTML splash status after the Flutter entrypoint has loaded. The web splash hardcodes the same English.
  ///
  /// In en, this message translates to:
  /// **'Starting CTRIM…'**
  String get startupStarting;

  /// First Flutter cover while Hive, Firebase, and App Check start, before fetch work
  ///
  /// In en, this message translates to:
  /// **'Getting the app ready…'**
  String get startupPreparing;

  /// Status shown when fetch work starts, before a load step finishes
  ///
  /// In en, this message translates to:
  /// **'Opening CTRIM…'**
  String get startupOpening;

  /// Startup progress after churches, groups, and related catalogues finish loading
  ///
  /// In en, this message translates to:
  /// **'Loading churches and groups…'**
  String get startupCatalogs;

  /// Startup progress after bulletin posts finish loading
  ///
  /// In en, this message translates to:
  /// **'Loading the bulletin…'**
  String get startupPosts;

  /// Startup progress after the people directory finishes loading
  ///
  /// In en, this message translates to:
  /// **'Loading people…'**
  String get startupPeople;

  /// Startup progress while stored credentials sign the user in
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get startupSigningIn;

  /// Temporary opening-cover verse body. Replace when the product owner supplies real copy.
  ///
  /// In en, this message translates to:
  /// **'The Lord is my shepherd; I shall not want.'**
  String get startupSnippetPlaceholderVerseOne;

  /// Temporary opening-cover verse reference. No Bible translation name.
  ///
  /// In en, this message translates to:
  /// **'Psalm 23:1'**
  String get startupSnippetPlaceholderVerseOneAttribution;

  /// Temporary opening-cover quote body. Replace when the product owner supplies real copy.
  ///
  /// In en, this message translates to:
  /// **'Thou hast made us for thyself, O Lord, and our heart is restless until it rests in thee.'**
  String get startupSnippetPlaceholderQuoteOne;

  /// Temporary opening-cover quote source.
  ///
  /// In en, this message translates to:
  /// **'Augustine of Hippo'**
  String get startupSnippetPlaceholderQuoteOneAttribution;

  /// Temporary opening-cover verse body. Replace when the product owner supplies real copy.
  ///
  /// In en, this message translates to:
  /// **'Come unto me, all ye that labour and are heavy laden, and I will give you rest.'**
  String get startupSnippetPlaceholderVerseTwo;

  /// Temporary opening-cover verse reference. No Bible translation name.
  ///
  /// In en, this message translates to:
  /// **'Matthew 11:28'**
  String get startupSnippetPlaceholderVerseTwoAttribution;

  /// Temporary opening-cover quote body. Replace when the product owner supplies real copy.
  ///
  /// In en, this message translates to:
  /// **'Faith is to believe what you do not see; the reward of this faith is to see what you believe.'**
  String get startupSnippetPlaceholderQuoteTwo;

  /// Temporary opening-cover quote source.
  ///
  /// In en, this message translates to:
  /// **'Augustine of Hippo'**
  String get startupSnippetPlaceholderQuoteTwoAttribution;

  /// Title for the people directory when showing all locations
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get volunteersTitle;

  /// Title for the people directory filtered by location
  ///
  /// In en, this message translates to:
  /// **'{location} People'**
  String volunteersTitleLocation(String location);

  /// Filter chip label to show people from every location
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get volunteersFilterAll;

  /// Filter chip for people who serve (leaders, ministries, or cell-group leaders)
  ///
  /// In en, this message translates to:
  /// **'Serving'**
  String get volunteersFilterServing;

  /// Show chip for the full Who's Who list. Selecting it turns Serving and Placeholders off.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get volunteersFilterEveryone;

  /// Hint text for the people directory search field
  ///
  /// In en, this message translates to:
  /// **'Search people...'**
  String get volunteersSearchHint;

  /// Empty state when the people list has no entries
  ///
  /// In en, this message translates to:
  /// **'No people found'**
  String get volunteersEmpty;

  /// Empty state when search returns no people
  ///
  /// In en, this message translates to:
  /// **'No people match \"{query}\"'**
  String volunteersEmptySearch(String query);

  /// Banner when a refined people search is empty but name matches exist without filters
  ///
  /// In en, this message translates to:
  /// **'No matches with current filters. Showing {count, plural, =1{1 person} other{{count} people}} who match without filters (other locations, everyone, and placeholders you can see).'**
  String volunteersSearchWithoutFiltersBanner(int count);

  /// Clears location/serving/role filters so search matches are easier to find
  ///
  /// In en, this message translates to:
  /// **'Widen search'**
  String get volunteersWidenSearch;

  /// Empty state when a location filter returns no people
  ///
  /// In en, this message translates to:
  /// **'No people in {location}'**
  String volunteersEmptyLocation(String location);

  /// Empty state when the Serving filter hides attendees
  ///
  /// In en, this message translates to:
  /// **'No serving people here. Turn off Serving to see everyone.'**
  String get volunteersEmptyServing;

  /// Empty state when Serving plus a location filter returns no people
  ///
  /// In en, this message translates to:
  /// **'No serving people in {location}. Turn off Serving to see everyone.'**
  String volunteersEmptyServingLocation(String location);

  /// FAB label for registering a new person
  ///
  /// In en, this message translates to:
  /// **'Register person'**
  String get registerUser;

  /// Personal home menu item for the people directory
  ///
  /// In en, this message translates to:
  /// **'Who\'s Who'**
  String get volunteersMenuTitle;

  /// Personal home menu subtitle for the people directory
  ///
  /// In en, this message translates to:
  /// **'Leaders, ministries, and members'**
  String get volunteersMenuSubtitle;

  /// Personal home section for Who's Who, team rota, and ministries
  ///
  /// In en, this message translates to:
  /// **'People & Teams'**
  String get peopleAndTeamsSectionTitle;

  /// Personal home section for everyday shortcuts
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get personalForYouSectionTitle;

  /// Personal home section that opens the Personal Surveys page
  ///
  /// In en, this message translates to:
  /// **'Surveys'**
  String get personalSurveysSectionTitle;

  /// Personal Settings page title and hub entry
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get personalSettingsPageTitle;

  /// Personal hub subtitle for opening the Settings page when signed in
  ///
  /// In en, this message translates to:
  /// **'Appearance, notifications, share, and account'**
  String get personalSettingsEntrySubtitle;

  /// Personal hub subtitle for opening the Settings page as a guest
  ///
  /// In en, this message translates to:
  /// **'Appearance, share, Slide Deck, and legal'**
  String get personalSettingsEntryGuestSubtitle;

  /// Settings row that opens the profile picture editor
  ///
  /// In en, this message translates to:
  /// **'Profile Picture'**
  String get personalSettingsProfilePictureTitle;

  /// Settings subtitle for changing the profile picture
  ///
  /// In en, this message translates to:
  /// **'Update your photo URL'**
  String get personalSettingsProfilePictureSubtitle;

  /// Settings row that opens share and add-to-home-screen
  ///
  /// In en, this message translates to:
  /// **'Share Web App'**
  String get personalSettingsShareTitle;

  /// Settings subtitle for sharing the web app
  ///
  /// In en, this message translates to:
  /// **'Share link or add to home screen'**
  String get personalSettingsShareSubtitle;

  /// Personal For You shortcut to the stakeholder product guide
  ///
  /// In en, this message translates to:
  /// **'Product Guide'**
  String get personalProductGuideTitle;

  /// Product Guide subtitle for guests
  ///
  /// In en, this message translates to:
  /// **'How the app works — open to everyone'**
  String get personalProductGuideGuestSubtitle;

  /// Product Guide subtitle for signed-in people
  ///
  /// In en, this message translates to:
  /// **'A short start if you serve or lead'**
  String get personalProductGuideSignedInSubtitle;

  /// Guest For You shortcut to sign in or register
  ///
  /// In en, this message translates to:
  /// **'Sign In or Create Account'**
  String get personalSignInTitle;

  /// Guest For You subtitle for sign in or register
  ///
  /// In en, this message translates to:
  /// **'Access your account or register'**
  String get personalSignInSubtitle;

  /// For You subtitle for My Posts
  ///
  /// In en, this message translates to:
  /// **'View your created posts'**
  String get personalMyPostsSubtitle;

  /// Personal home menu item for the current user's schedule
  ///
  /// In en, this message translates to:
  /// **'My Schedule'**
  String get mySchedule;

  /// Personal home menu subtitle for the schedule page
  ///
  /// In en, this message translates to:
  /// **'View your tasks and roles'**
  String get myScheduleSubtitle;

  /// Empty state on Personal home schedule dashboard card
  ///
  /// In en, this message translates to:
  /// **'No upcoming tasks assigned for now.'**
  String get personalScheduleEmpty;

  /// Opens the full schedule page from Personal home
  ///
  /// In en, this message translates to:
  /// **'View Full Schedule'**
  String get personalScheduleViewFull;

  /// Opens full schedule when more than three upcoming posts
  ///
  /// In en, this message translates to:
  /// **'View All {count} Upcoming'**
  String personalScheduleViewAll(int count);

  /// Opens the full Ministry Schedule from the Personal dashboard card
  ///
  /// In en, this message translates to:
  /// **'View ministry schedule'**
  String get personalMinistryScheduleView;

  /// Personal Ministry Schedule card when the next services have no slots for the person's ministries
  ///
  /// In en, this message translates to:
  /// **'No ministry slots coming up.'**
  String get personalMinistryScheduleEmpty;

  /// A ministry square whose slots all have someone, and the viewer is not on it
  ///
  /// In en, this message translates to:
  /// **'Covered'**
  String get personalMinistryScheduleCovered;

  /// A ministry square with no slots in the Personal home lookahead
  ///
  /// In en, this message translates to:
  /// **'Nothing soon'**
  String get personalMinistryScheduleQuiet;

  /// Retries loading the Personal Ministry Schedule card
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get personalMinistryScheduleRetry;

  /// Title for Personal home cell groups dashboard card
  ///
  /// In en, this message translates to:
  /// **'Cell Groups'**
  String get personalCellGroupsTitle;

  /// Subtitle for Personal home cell groups dashboard card
  ///
  /// In en, this message translates to:
  /// **'Your groups and upcoming meetings'**
  String get personalCellGroupsSubtitle;

  /// Encouraging empty state when user belongs to no cell groups
  ///
  /// In en, this message translates to:
  /// **'You are not in a cell group yet. Browse groups to find one that fits you.'**
  String get personalCellGroupsEmpty;

  /// CTA on Personal home to open the Cell Groups section
  ///
  /// In en, this message translates to:
  /// **'Browse Cell Groups'**
  String get personalCellGroupsBrowse;

  /// Message when member has groups but no upcoming CG meetings
  ///
  /// In en, this message translates to:
  /// **'No upcoming meetings in the next 8 weeks.'**
  String get personalCellGroupsNoUpcoming;

  /// Leader line on Personal home cell group rows
  ///
  /// In en, this message translates to:
  /// **'Led by {leader}'**
  String personalCellGroupLedBy(String leader);

  /// Fallback when a cell group leader cannot be resolved
  ///
  /// In en, this message translates to:
  /// **'Leader TBC'**
  String get personalCellGroupLeaderTbc;

  /// Overflow hint when more than three CG meetings exist
  ///
  /// In en, this message translates to:
  /// **'And {count} more upcoming meetings'**
  String personalCellGroupsMoreMeetings(int count);

  /// Fallback when a schedule post has no event date
  ///
  /// In en, this message translates to:
  /// **'Date TBC'**
  String get personalScheduleDateTbc;

  /// Chip on schedule preview when user has multiple roles on one post
  ///
  /// In en, this message translates to:
  /// **'{count} roles'**
  String personalScheduleRolesCount(int count);

  /// Fallback title when event head is missing on schedule preview
  ///
  /// In en, this message translates to:
  /// **'Untitled event'**
  String get personalScheduleUntitledEvent;

  /// Personal home item and page title for the team serving rota
  ///
  /// In en, this message translates to:
  /// **'Ministry Schedule'**
  String get teamRota;

  /// Personal home subtitle for the team rota page
  ///
  /// In en, this message translates to:
  /// **'What your ministries are down for'**
  String get teamRotaSubtitle;

  /// Date window shown on the team rota page
  ///
  /// In en, this message translates to:
  /// **'Next {months} months'**
  String teamRotaHorizon(int months);

  /// Progress message while fetching dated posts for the team rota
  ///
  /// In en, this message translates to:
  /// **'Loading upcoming posts…'**
  String get teamRotaLoadingHeads;

  /// Progress message while fetching post programmes for the team rota
  ///
  /// In en, this message translates to:
  /// **'Loading programmes…'**
  String get teamRotaLoadingProgrammes;

  /// Error title when the team rota fetch fails
  ///
  /// In en, this message translates to:
  /// **'Could not load ministry schedule'**
  String get teamRotaCouldNotLoad;

  /// Empty state title when filters yield no tagged programme roles
  ///
  /// In en, this message translates to:
  /// **'No ministry slots in this window'**
  String get teamRotaEmptyTitle;

  /// Empty state body when the team rota has no matching slots
  ///
  /// In en, this message translates to:
  /// **'Programme roles for the selected ministries will show here, including slots that still need people. Clear the ministry filters to see every tagged slot. Tap a slot to see who is on it.'**
  String get teamRotaEmptyBody;

  /// Label when a team rota slot has no people yet
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get teamRotaUnassigned;

  /// Section label for location chips on the team rota
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get teamRotaFilterLocation;

  /// Section label for ministry chips on the team rota
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get teamRotaFilterTeams;

  /// App bar button that opens the team rota location and ministry sheet
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get teamRotaFilterTooltip;

  /// Title of the team rota filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Filter schedule'**
  String get teamRotaFilterSheetTitle;

  /// Subtitle of the team rota filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Location and open slots'**
  String get teamRotaFilterSheetSubtitle;

  /// Expansion title nesting secondary refine-sheet controls
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get refineMoreFilters;

  /// Clears every selected ministry on the team rota
  ///
  /// In en, this message translates to:
  /// **'Clear ministries'**
  String get teamRotaClearMinistries;

  /// Empty-state button that opens the team rota filter sheet
  ///
  /// In en, this message translates to:
  /// **'Change filter'**
  String get teamRotaChangeFilter;

  /// App bar action on the event schedule page that opens the post
  ///
  /// In en, this message translates to:
  /// **'Open post'**
  String get teamRotaOpenPost;

  /// Muted label on a schedule line that is outside the ministry filter and has no people
  ///
  /// In en, this message translates to:
  /// **'No one assigned'**
  String get teamRotaNoOneAssigned;

  /// Section label in the team rota filter sheet
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get teamRotaFilterShow;

  /// Filter that keeps only empty programme slots on the team rota
  ///
  /// In en, this message translates to:
  /// **'Needs people'**
  String get teamRotaNeedsPeople;

  /// Explains the Needs people filter on the team rota
  ///
  /// In en, this message translates to:
  /// **'Only slots that still need someone'**
  String get teamRotaNeedsPeopleSubtitle;

  /// Filter that includes ministry slots which do not need a named person
  ///
  /// In en, this message translates to:
  /// **'Shared responsibilities'**
  String get teamRotaSharedResponsibilities;

  /// Explains the Shared responsibilities filter on Ministry Schedule
  ///
  /// In en, this message translates to:
  /// **'Ministry slots that do not need a named person'**
  String get teamRotaSharedResponsibilitiesSubtitle;

  /// Quiet label on an empty ministry slot that does not need a named person
  ///
  /// In en, this message translates to:
  /// **'Shared responsibility'**
  String get teamRotaSharedResponsibility;

  /// Schedule editor switch, on when the slot is a vacancy until someone is named
  ///
  /// In en, this message translates to:
  /// **'Needs a named person'**
  String get scheduleNeedsNamedPerson;

  /// Explains the Needs a named person switch on a schedule item
  ///
  /// In en, this message translates to:
  /// **'Turn off when Ministry Schedule should not ask anyone to fill this slot'**
  String get scheduleNeedsNamedPersonHint;

  /// Marks a team rota slot the signed-in person is assigned to
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get teamRotaYou;

  /// How many empty slots one ministry-schedule event still has
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 needs people} other{{count} need people}}'**
  String teamRotaCardGaps(int count);

  /// Marks a ministry-schedule event the signed-in person is on
  ///
  /// In en, this message translates to:
  /// **'You\'re serving'**
  String get teamRotaYoureServing;

  /// Names the one schedule slot the signed-in person is on
  ///
  /// In en, this message translates to:
  /// **'You\'re on {role}'**
  String teamRotaYoureOnOne(String role);

  /// Names the two schedule slots the signed-in person is on
  ///
  /// In en, this message translates to:
  /// **'You\'re on {first} and {second}'**
  String teamRotaYoureOnTwo(String first, String second);

  /// Names the three schedule slots the signed-in person is on
  ///
  /// In en, this message translates to:
  /// **'You\'re on {first}, {second}, and {third}'**
  String teamRotaYoureOnThree(String first, String second, String third);

  /// Names the first two schedule slots and how many more the signed-in person is on
  ///
  /// In en, this message translates to:
  /// **'You\'re on {first}, {second}, and {extra} more'**
  String teamRotaYoureOnMore(String first, String second, int extra);

  /// Heading for people covering a stretch of the event on the whole-schedule page
  ///
  /// In en, this message translates to:
  /// **'On duty'**
  String get teamRotaOnDuty;

  /// Heading for the timed sequence on the whole-schedule page
  ///
  /// In en, this message translates to:
  /// **'Running order'**
  String get teamRotaRunningOrder;

  /// A running-order slot uses the same people as an on-duty role
  ///
  /// In en, this message translates to:
  /// **'Same as {title}'**
  String teamRotaSameAs(String title);

  /// How many people are on a schedule slot when the faces are abbreviated
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String teamRotaPeopleCount(int count);

  /// Needs people card when the current ministry-schedule filters have no empty slots
  ///
  /// In en, this message translates to:
  /// **'Every slot in this view has someone'**
  String get teamRotaGapsCovered;

  /// Restores the ministry schedule to the signed-in person's ministries
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get teamRotaMine;

  /// Clears the ministry filter so every tagged slot at the current location shows
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get teamRotaAll;

  /// Adds the signed-in person to a ministry-schedule slot they belong to
  ///
  /// In en, this message translates to:
  /// **'I\'ll do this'**
  String get teamRotaClaim;

  /// Removes the signed-in person from a ministry-schedule slot
  ///
  /// In en, this message translates to:
  /// **'Take me off'**
  String get teamRotaRelease;

  /// Opens the people picker for one team rota slot
  ///
  /// In en, this message translates to:
  /// **'Assign people'**
  String get teamRotaAssignPeople;

  /// Confirms before editing people on a slot tagged for more than one ministry
  ///
  /// In en, this message translates to:
  /// **'This slot is shared'**
  String get teamRotaSharedSlotTitle;

  /// Names the ministries that share one programme slot
  ///
  /// In en, this message translates to:
  /// **'This slot is tagged for {ministries}. Saving updates the people for every ministry on it.'**
  String teamRotaSharedSlotBody(String ministries);

  /// Shared-slot confirmation when ministry names are unavailable
  ///
  /// In en, this message translates to:
  /// **'This slot belongs to more than one ministry. Saving updates the people for every ministry on it.'**
  String get teamRotaSharedSlotBodyGeneric;

  /// Progress title while team rota assignments are saved
  ///
  /// In en, this message translates to:
  /// **'Saving lineup'**
  String get teamRotaSavingAssignees;

  /// Error title when a team rota assignment fails to save
  ///
  /// In en, this message translates to:
  /// **'Could not save the lineup'**
  String get teamRotaCouldNotSave;

  /// Shown when the programme role disappeared before the lineup was saved
  ///
  /// In en, this message translates to:
  /// **'That slot is no longer on the post.'**
  String get teamRotaRoleMissing;

  /// Heading for the people who lead the one ministry selected on the team rota
  ///
  /// In en, this message translates to:
  /// **'{ministry} heads'**
  String teamRotaMinistryHeads(String ministry);

  /// Badge shown when a volunteer can create events
  ///
  /// In en, this message translates to:
  /// **'Leader'**
  String get userProfileLeaderBadge;

  /// Badge shown when a volunteer is an area admin
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get userProfileAdminBadge;

  /// Badge shown when a volunteer leads an active or paused cell group
  ///
  /// In en, this message translates to:
  /// **'CG Leader'**
  String get userProfileCellGroupLeaderBadge;

  /// Section title on a profile for cell group membership
  ///
  /// In en, this message translates to:
  /// **'Cell groups'**
  String get userProfileCellGroups;

  /// Message when a person is not listed on any cell group roster or as a leader
  ///
  /// In en, this message translates to:
  /// **'Not in a cell group.'**
  String get userProfileNoCellGroups;

  /// Profile note when the person checked in at a cell group meeting in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'Attended in the past 3 weeks'**
  String get userProfileCellGroupAttendedRecent;

  /// Profile attendance summary with meeting count in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Attended 1 cell group meeting in the past 3 weeks} other{Attended {count} cell group meetings in the past 3 weeks}}'**
  String userProfileCellGroupMeetingsAttendedCount(int count);

  /// Profile summary when the person led linked cell group meetings in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Hosted 1 cell group meeting in the past 3 weeks} other{Hosted {count} cell group meetings in the past 3 weeks}}'**
  String userProfileCellGroupMeetingsHostedCount(int count);

  /// Profile summary when the person both hosted and attended as a guest in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Took part in 1 cell group meeting in the past 3 weeks} other{Took part in {count} cell group meetings in the past 3 weeks}}'**
  String userProfileCellGroupMeetingsParticipatedCount(int count);

  /// Suffix when attendance spans multiple cell groups
  ///
  /// In en, this message translates to:
  /// **'across {count, plural, =1{1 group} other{{count} groups}}'**
  String userProfileCellGroupGroupsAttendedSuffix(int count);

  /// Profile note when the person did not check in at a cell group meeting in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'No cell group attendance in the past 3 weeks'**
  String get userProfileCellGroupNoAttendanceRecent;

  /// Heading above the past few cell group meeting rows on a profile
  ///
  /// In en, this message translates to:
  /// **'Recent meetings'**
  String get userProfileCellGroupRecentMeetings;

  /// Collapsed subtitle showing how many recent cell group meetings are listed
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 meeting} other{{count} meetings}}'**
  String userProfileCellGroupRecentMeetingsCount(int count);

  /// Subtitle when the person checked in at that cell group meeting
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get userProfileCellGroupMeetingAttended;

  /// Subtitle when the person led the cell group for that meeting
  ///
  /// In en, this message translates to:
  /// **'Hosted'**
  String get userProfileCellGroupMeetingHosted;

  /// Subtitle when the person did not check in at that cell group meeting
  ///
  /// In en, this message translates to:
  /// **'Not checked in'**
  String get userProfileCellGroupMeetingMissed;

  /// Profile section heading for the journal progress banner
  ///
  /// In en, this message translates to:
  /// **'Devotionals'**
  String get userProfileDevotionals;

  /// Profile banner when at least one recent journal day is submitted
  ///
  /// In en, this message translates to:
  /// **'{submitted, plural, =1{Submitted 1 of {total} journal days this week} other{Submitted {submitted} of {total} journal days this week}}'**
  String userProfileDevotionalsSubmittedCount(int submitted, int total);

  /// Profile banner when no recent journal day is submitted
  ///
  /// In en, this message translates to:
  /// **'No journal days submitted this week'**
  String get userProfileDevotionalsNoneSubmitted;

  /// Day chip when that journal day is not submitted
  ///
  /// In en, this message translates to:
  /// **'Not submitted'**
  String get userProfileDevotionalsNotSubmitted;

  /// Empty state when membership exists but no past-window CG posts were found
  ///
  /// In en, this message translates to:
  /// **'No linked cell group meetings in the past 3 weeks'**
  String get userProfileCellGroupNoRecentMeetings;

  /// Section title on a volunteer profile for schedule preview
  ///
  /// In en, this message translates to:
  /// **'Upcoming tasks'**
  String get userProfileUpcomingTasks;

  /// Message when a volunteer has no upcoming schedule items
  ///
  /// In en, this message translates to:
  /// **'No upcoming tasks assigned.'**
  String get userProfileNoUpcomingTasks;

  /// Button to open the full schedule page
  ///
  /// In en, this message translates to:
  /// **'View full schedule'**
  String get userProfileViewFullSchedule;

  /// Button to open posts the volunteer authors or contributes to
  ///
  /// In en, this message translates to:
  /// **'View posts'**
  String get userProfileViewPosts;

  /// Section title for recent bulletin posts this person contributes to
  ///
  /// In en, this message translates to:
  /// **'Recent contributor posts'**
  String get userProfileContributorPosts;

  /// Empty state when this person has no contributor posts in the loaded bulletin
  ///
  /// In en, this message translates to:
  /// **'Not a contributor on any posts yet.'**
  String get userProfileNoContributorPosts;

  /// App bar action for admins to edit a volunteer profile
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get userProfileEditUser;

  /// Fallback event title on profile schedule preview
  ///
  /// In en, this message translates to:
  /// **'Untitled event'**
  String get userProfileUntitledEvent;

  /// Section title for the last few volunteer activity records
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get userProfileRecentActivity;

  /// Empty state when a volunteer has no recorded activity
  ///
  /// In en, this message translates to:
  /// **'No recent activity'**
  String get userProfileNoRecentActivity;

  /// Area-admin button to open the full activity paper trail
  ///
  /// In en, this message translates to:
  /// **'View all activity'**
  String get userProfileViewAllActivity;

  /// App bar title for the full volunteer activity log
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get userActivityPageTitle;

  /// Access denied copy on the full activity page
  ///
  /// In en, this message translates to:
  /// **'Only area admins can view the full activity log.'**
  String get userActivityDenied;

  /// Generic cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Generic save button label
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Button to clear selected tag filters
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get userTagsFilterClear;

  /// Section label for assigning tags to a volunteer
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get userTagsAssignLabel;

  /// Hint on the programme-role editor that ministries mark slot ownership, not named people
  ///
  /// In en, this message translates to:
  /// **'Ministries for this slot — separate from who is assigned.'**
  String get userTagsScheduleHint;

  /// Message when no user tags exist for assignment
  ///
  /// In en, this message translates to:
  /// **'No ministries yet. Area admins can add them from View Ministries.'**
  String get userTagsNoneAvailable;

  /// Empty selected state on Manage ministries pickers
  ///
  /// In en, this message translates to:
  /// **'No ministries selected'**
  String get userTagsNoneSelected;

  /// Opens the multi-select ministry catalogue picker
  ///
  /// In en, this message translates to:
  /// **'Manage ministries'**
  String get userTagsManage;

  /// Title of the full-screen ministry multi-select page
  ///
  /// In en, this message translates to:
  /// **'Select ministries'**
  String get userTagsSelectTitle;

  /// Search field hint on the ministry multi-select page
  ///
  /// In en, this message translates to:
  /// **'Search ministries'**
  String get userTagsSearchHint;

  /// Opens the speaker people picker on Title & details
  ///
  /// In en, this message translates to:
  /// **'Manage speakers'**
  String get manageSpeakers;

  /// Speaker picker button when none are selected yet
  ///
  /// In en, this message translates to:
  /// **'Select speakers'**
  String get selectSpeakers;

  /// One-line helper under Speakers on Title & details
  ///
  /// In en, this message translates to:
  /// **'Up to 3. First person is the cover when the post has no photo.'**
  String get speakersFieldHint;

  /// Collapsed Related / period parent block on Title & details
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get titleDetailsMoreOptions;

  /// Collapsed All day / Online block on Date & location
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get editDateMoreOptions;

  /// Removes the event start from the start edit sheet
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get editDateClearStart;

  /// Optional maps URL under Location on Date & location
  ///
  /// In en, this message translates to:
  /// **'Map link (optional)'**
  String get editDateMapLinkOptional;

  /// Single help dialog for address and map link on Date & location
  ///
  /// In en, this message translates to:
  /// **'Paste a street address or meeting link. A map link helps people find the place.'**
  String get editDateLocationHelp;

  /// Title for the admin page that manages volunteer tag definitions
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get manageUserTagsTitle;

  /// Action to create a new volunteer tag
  ///
  /// In en, this message translates to:
  /// **'Add ministry'**
  String get manageUserTagsAdd;

  /// Empty state on the manage tags page
  ///
  /// In en, this message translates to:
  /// **'No ministries yet. Add ministries like Worship, Technical, or Usher.'**
  String get manageUserTagsEmpty;

  /// Button to seed default volunteer tags
  ///
  /// In en, this message translates to:
  /// **'Add starter ministries'**
  String get manageUserTagsSeedDefaults;

  /// Status label for an active tag
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get manageUserTagsActive;

  /// Status label for a deactivated tag
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get manageUserTagsInactive;

  /// Reorder a tag higher in the list
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get manageUserTagsMoveUp;

  /// Reorder a tag lower in the list
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get manageUserTagsMoveDown;

  /// Edit an existing tag
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get manageUserTagsEdit;

  /// Deactivate a tag so it cannot be assigned
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get manageUserTagsDeactivate;

  /// Reactivate a deactivated tag
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get manageUserTagsActivate;

  /// Delete a tag definition
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get manageUserTagsDelete;

  /// Label for the tag name field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get manageUserTagsNameLabel;

  /// Label for the optional tag color picker
  ///
  /// In en, this message translates to:
  /// **'Color (optional)'**
  String get manageUserTagsColorLabel;

  /// Clears the optional tag color
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get catalogColorNone;

  /// Semantic label for the color picker hue bar
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get catalogColorHue;

  /// Semantic label for the saturation and brightness square
  ///
  /// In en, this message translates to:
  /// **'Shade'**
  String get catalogColorShade;

  /// Create a new tag
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get manageUserTagsCreate;

  /// Confirmation before deleting a tag
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String manageUserTagsDeleteConfirm(String name);

  /// Error when trying to delete a tag that is still assigned
  ///
  /// In en, this message translates to:
  /// **'Cannot delete — {count} people are still in this ministry. Deactivate it instead.'**
  String manageUserTagsDeleteBlocked(int count);

  /// Personal home admin menu item for managing tags
  ///
  /// In en, this message translates to:
  /// **'View Ministries'**
  String get manageUserTagsMenuTitle;

  /// Personal home admin menu subtitle for managing tags
  ///
  /// In en, this message translates to:
  /// **'Create and edit ministries'**
  String get manageUserTagsMenuSubtitle;

  /// Switch on the ministry editor so guests can see this label
  ///
  /// In en, this message translates to:
  /// **'Visible to guests'**
  String get manageUserTagsVisibleToGuests;

  /// Explains that hiding a ministry only hides the label
  ///
  /// In en, this message translates to:
  /// **'Turn off to hide this label from guests on profiles, schedule details, and View Ministries. People and schedule lines still show.'**
  String get manageUserTagsVisibleToGuestsSubtitle;

  /// Status on the ministry list when guests do not see the label
  ///
  /// In en, this message translates to:
  /// **'Hidden from guests'**
  String get manageUserTagsHiddenFromGuests;

  /// Label for the ministry description field
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get manageUserTagsDescriptionLabel;

  /// Label for the ministry main graphic URL
  ///
  /// In en, this message translates to:
  /// **'Image URL'**
  String get manageUserTagsImageUrlLabel;

  /// Hint for the ministry main graphic URL
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get manageUserTagsImageUrlHint;

  /// Hint for the ministry description field
  ///
  /// In en, this message translates to:
  /// **'What this ministry does'**
  String get manageUserTagsDescriptionHint;

  /// Admin list note when a ministry has no description
  ///
  /// In en, this message translates to:
  /// **'No description yet'**
  String get manageUserTagsDescriptionMissing;

  /// Personal menu subtitle for the public ministry page
  ///
  /// In en, this message translates to:
  /// **'What each ministry is for'**
  String get userTagsBrowseSubtitle;

  /// Empty state on the ministry page for people who cannot manage tags
  ///
  /// In en, this message translates to:
  /// **'No ministries to show yet.'**
  String get userTagsBrowseEmpty;

  /// Loading message on the ministry page
  ///
  /// In en, this message translates to:
  /// **'Loading ministries…'**
  String get userTagsLoading;

  /// Placeholder on a ministry detail page when there is no description
  ///
  /// In en, this message translates to:
  /// **'More about this ministry will be added here.'**
  String get userTagsDetailEmpty;

  /// Shown when a ministry was removed while its detail page is open
  ///
  /// In en, this message translates to:
  /// **'This ministry is no longer available.'**
  String get userTagsUnavailable;

  /// Heading above the church-location chips on a ministry page
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get userTagDetailLocation;

  /// Shown on a ministry page when there are no active locations
  ///
  /// In en, this message translates to:
  /// **'Church locations are not set up yet, so heads, members, and photos cannot be shown by site.'**
  String get userTagDetailNoLocations;

  /// Section title for department heads at the selected church location
  ///
  /// In en, this message translates to:
  /// **'Heads'**
  String get userTagDetailHeads;

  /// Subtitle under the heads section on a ministry page
  ///
  /// In en, this message translates to:
  /// **'Who leads this ministry at {location}'**
  String userTagDetailHeadsSubtitle(String location);

  /// Empty state when a ministry has no heads at the selected location
  ///
  /// In en, this message translates to:
  /// **'No heads listed for {location} yet.'**
  String userTagDetailHeadsEmpty(String location);

  /// Button for an area admin to pick department heads at one location
  ///
  /// In en, this message translates to:
  /// **'Choose heads'**
  String get userTagDetailChooseHeads;

  /// Section title for people who have this ministry at the selected location
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get userTagDetailMembers;

  /// Subtitle under the members section on a ministry page
  ///
  /// In en, this message translates to:
  /// **'People in this ministry at {location}'**
  String userTagDetailMembersSubtitle(String location);

  /// Empty state when no active people at the location carry the tag
  ///
  /// In en, this message translates to:
  /// **'No one at {location} is in this ministry yet.'**
  String userTagDetailMembersEmpty(String location);

  /// Section title for the ministry photo album at one location
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get userTagDetailGallery;

  /// Subtitle under the photo album on a ministry page
  ///
  /// In en, this message translates to:
  /// **'Photos from {location}'**
  String userTagDetailGallerySubtitle(String location);

  /// Empty photo album shown to area admins on a ministry page
  ///
  /// In en, this message translates to:
  /// **'No photos for {location} yet.'**
  String userTagDetailGalleryEmpty(String location);

  /// Button to add a photo to a ministry album
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get userTagDetailAddPhoto;

  /// Title of the confirmation dialog that removes a ministry photo
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get userTagDetailRemovePhoto;

  /// Confirmation body before deleting a ministry photo
  ///
  /// In en, this message translates to:
  /// **'Remove this photo from {location}?'**
  String userTagDetailRemovePhotoConfirm(String location);

  /// Shown when someone tries to add a video to a ministry album
  ///
  /// In en, this message translates to:
  /// **'Ministry albums only support images.'**
  String get userTagDetailPhotosImagesOnly;

  /// Shown when a ministry album is at the photo cap
  ///
  /// In en, this message translates to:
  /// **'This location already has the maximum of {count} photos.'**
  String userTagDetailGalleryFull(int count);

  /// Section title for future schedule roles of a ministry
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get userTagDetailUpcoming;

  /// Window shown under upcoming ministry schedule roles
  ///
  /// In en, this message translates to:
  /// **'Next {months} months at {location}'**
  String userTagDetailUpcomingSubtitle(int months, String location);

  /// Section title for past schedule roles of a ministry
  ///
  /// In en, this message translates to:
  /// **'Already done'**
  String get userTagDetailPast;

  /// Window shown under past ministry schedule roles
  ///
  /// In en, this message translates to:
  /// **'Previous {months} months at {location}'**
  String userTagDetailPastSubtitle(int months, String location);

  /// Empty state for future ministry schedule roles
  ///
  /// In en, this message translates to:
  /// **'No upcoming slots for this ministry at {location}.'**
  String userTagDetailScheduleEmptyUpcoming(String location);

  /// Empty state for past ministry schedule roles
  ///
  /// In en, this message translates to:
  /// **'No past slots for this ministry at {location} in this window.'**
  String userTagDetailScheduleEmptyPast(String location);

  /// Progress message while a ministry page loads dated posts
  ///
  /// In en, this message translates to:
  /// **'Loading posts…'**
  String get userTagDetailScheduleLoading;

  /// Progress message while a ministry page loads programme roles
  ///
  /// In en, this message translates to:
  /// **'Loading programmes…'**
  String get userTagDetailScheduleLoadingProgrammes;

  /// Error title when the ministry schedule fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load this ministry\'s schedule'**
  String get userTagDetailScheduleCouldNotLoad;

  /// Shown when saving heads or photos on a ministry fails
  ///
  /// In en, this message translates to:
  /// **'Could not save this ministry. Try again.'**
  String get userTagDetailCouldNotSave;

  /// Button to clear selected post tag filters on the bulletin
  ///
  /// In en, this message translates to:
  /// **'Clear tags'**
  String get postTagsFilterClear;

  /// Section label for assigning content tags to a post or template
  ///
  /// In en, this message translates to:
  /// **'Content tags'**
  String get postTagsAssignLabel;

  /// Message when no post tags exist for assignment
  ///
  /// In en, this message translates to:
  /// **'No post tags yet. Area admins can create tags in Admin Tools.'**
  String get postTagsNoneAvailable;

  /// Summary when a post has no content tags assigned
  ///
  /// In en, this message translates to:
  /// **'No tags selected'**
  String get postTagsNoneSelected;

  /// Opens the searchable post tag picker
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get postTagsManage;

  /// Title for the full-screen post tag picker
  ///
  /// In en, this message translates to:
  /// **'Select content tags'**
  String get postTagsSelectTitle;

  /// Search hint on the post tag picker
  ///
  /// In en, this message translates to:
  /// **'Search tags...'**
  String get postTagsSearchHint;

  /// Filter chip to show only post tags that drive push streams
  ///
  /// In en, this message translates to:
  /// **'Notification streams'**
  String get postTagsNotifiableFilter;

  /// Title for the signed-in page that lists post content tags
  ///
  /// In en, this message translates to:
  /// **'Post Tags'**
  String get managePostTagsTitle;

  /// Action to create a new post content tag
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get managePostTagsAdd;

  /// Empty state on the post tags page for area admins
  ///
  /// In en, this message translates to:
  /// **'No post tags yet. Add labels such as Sunday Worship or Midweek so people can filter the bulletin.'**
  String get managePostTagsEmpty;

  /// Button to seed default post tags with Belfast stream kinds
  ///
  /// In en, this message translates to:
  /// **'Add starter tags'**
  String get managePostTagsSeedDefaults;

  /// Status label for an active post tag
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get managePostTagsActive;

  /// Status label for a deactivated post tag
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get managePostTagsInactive;

  /// Reorder a post tag higher in the list
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get managePostTagsMoveUp;

  /// Reorder a post tag lower in the list
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get managePostTagsMoveDown;

  /// Edit an existing post tag
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get managePostTagsEdit;

  /// Deactivate a post tag so it cannot be assigned
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get managePostTagsDeactivate;

  /// Reactivate a deactivated post tag
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get managePostTagsActivate;

  /// Delete a post tag definition
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get managePostTagsDelete;

  /// Label for the post tag name field
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get managePostTagsNameLabel;

  /// Label for the optional post tag color picker
  ///
  /// In en, this message translates to:
  /// **'Color (optional)'**
  String get managePostTagsColorLabel;

  /// Label for optional FCM stream kind on a post tag
  ///
  /// In en, this message translates to:
  /// **'Notify stream kind (optional)'**
  String get managePostTagsStreamKindLabel;

  /// Helper text explaining location + stream kind FCM topic derivation
  ///
  /// In en, this message translates to:
  /// **'Combined with post location, e.g. sunday-service → belfast-sunday-service'**
  String get managePostTagsStreamKindHelper;

  /// Shows the stream kind on a post tag list tile
  ///
  /// In en, this message translates to:
  /// **'Notifies: {kind}'**
  String managePostTagsStreamKindHint(String kind);

  /// Shown when a post tag has no stream kind
  ///
  /// In en, this message translates to:
  /// **'Filter only (no notifications)'**
  String get managePostTagsNoStream;

  /// Create a new post tag
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get managePostTagsCreate;

  /// Confirmation before deleting a post tag
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String managePostTagsDeleteConfirm(String name);

  /// Error when trying to delete a post tag that is still assigned
  ///
  /// In en, this message translates to:
  /// **'Cannot delete — {count} posts still have this tag. Deactivate it instead.'**
  String managePostTagsDeleteBlocked(int count);

  /// Personal home menu item for the post tags page
  ///
  /// In en, this message translates to:
  /// **'Post Tags'**
  String get managePostTagsMenuTitle;

  /// Personal home menu subtitle for the post tags page
  ///
  /// In en, this message translates to:
  /// **'Attendance and recent posts'**
  String get managePostTagsMenuSubtitle;

  /// Label for the short post tag description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get managePostTagsDescriptionLabel;

  /// Hint for the short post tag description
  ///
  /// In en, this message translates to:
  /// **'What these posts are for'**
  String get managePostTagsDescriptionHint;

  /// Label for the post tag cover image URL
  ///
  /// In en, this message translates to:
  /// **'Image URL'**
  String get managePostTagsImageUrlLabel;

  /// Hint for the post tag cover image URL
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get managePostTagsImageUrlHint;

  /// Empty state on the post tags page for people who cannot manage tags
  ///
  /// In en, this message translates to:
  /// **'No post tags to show yet.'**
  String get postTagsBrowseEmpty;

  /// Shown when a guest opens the post tags page
  ///
  /// In en, this message translates to:
  /// **'Sign in to view post tags.'**
  String get postTagsSignedInOnly;

  /// Status while the post tags list is loading
  ///
  /// In en, this message translates to:
  /// **'Loading post tags…'**
  String get postTagsLoading;

  /// Section title for post tag event and attendance totals
  ///
  /// In en, this message translates to:
  /// **'By location'**
  String get postTagDetailStatsTitle;

  /// Window shown under post tag location totals
  ///
  /// In en, this message translates to:
  /// **'Already held, and what\'s still ahead'**
  String get postTagDetailStatsSubtitle;

  /// Placeholder when a post tag has no description
  ///
  /// In en, this message translates to:
  /// **'More about this tag will be added here.'**
  String get postTagDetailDescriptionEmpty;

  /// Heading above the location chips on a post tag
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get postTagDetailLocation;

  /// Chip that clears the location filter on a post tag
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get postTagDetailAllLocations;

  /// Section title for past post tag totals
  ///
  /// In en, this message translates to:
  /// **'So far'**
  String get postTagDetailProgressTitle;

  /// Window for past post tag totals across every location
  ///
  /// In en, this message translates to:
  /// **'Past 2 months'**
  String get postTagDetailProgressSubtitle;

  /// Window for past post tag totals at one location
  ///
  /// In en, this message translates to:
  /// **'Past 2 months at {location}'**
  String postTagDetailProgressSubtitleAt(String location);

  /// Explains that upcoming posts are left out of the past totals
  ///
  /// In en, this message translates to:
  /// **'Today and the next 3 weeks are listed under Coming up, and are not part of these totals.'**
  String get postTagDetailProgressFootnote;

  /// Stat tile for how many tagged posts have already been held
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get postTagDetailEventsLabel;

  /// Hint under the events stat on a post tag
  ///
  /// In en, this message translates to:
  /// **'Already held'**
  String get postTagDetailEventsHint;

  /// Stat tile for attendance on a post tag
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get postTagDetailAttendedLabel;

  /// Hint under the attendance stat on a post tag
  ///
  /// In en, this message translates to:
  /// **'Total on these posts'**
  String get postTagDetailAttendedHint;

  /// Stat tile for average attendance on a post tag
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get postTagDetailAverageLabel;

  /// Hint under the average attendance stat on a post tag
  ///
  /// In en, this message translates to:
  /// **'Per event, including none recorded'**
  String get postTagDetailAverageHint;

  /// Compact average attendance on a location row
  ///
  /// In en, this message translates to:
  /// **'avg {value}'**
  String postTagDetailAverageShort(String value);

  /// Stat tile for interest on a post tag
  ///
  /// In en, this message translates to:
  /// **'Interested'**
  String get postTagDetailInterestedLabel;

  /// Hint under the interested stat on a post tag
  ///
  /// In en, this message translates to:
  /// **'Total on these posts'**
  String get postTagDetailInterestedHint;

  /// Upcoming post count on a location row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 coming up} other{{count} coming up}}'**
  String postTagDetailComingUp(int count);

  /// Subtitle for the weekly chart on a post tag
  ///
  /// In en, this message translates to:
  /// **'Weekly posts with this tag'**
  String get postTagDetailTrendSubtitle;

  /// Caption under the weekly chart on a post tag
  ///
  /// In en, this message translates to:
  /// **'Weekly · past 2 months'**
  String get postTagDetailTrendWeeklyHint;

  /// Section title for upcoming posts with this tag
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get postTagDetailUpcomingTitle;

  /// Window for upcoming posts with this tag
  ///
  /// In en, this message translates to:
  /// **'Next 3 weeks'**
  String get postTagDetailUpcomingSubtitle;

  /// Window for upcoming posts with this tag at one location
  ///
  /// In en, this message translates to:
  /// **'Next 3 weeks at {location}'**
  String postTagDetailUpcomingSubtitleAt(String location);

  /// Empty state when a post tag has no upcoming posts
  ///
  /// In en, this message translates to:
  /// **'Nothing dated with this tag in the next 3 weeks.'**
  String get postTagDetailUpcomingEmpty;

  /// Section title for past posts with this tag
  ///
  /// In en, this message translates to:
  /// **'Recent posts'**
  String get postTagDetailRecentTitle;

  /// Window for recent posts with this tag
  ///
  /// In en, this message translates to:
  /// **'Past 2 months'**
  String get postTagDetailRecentSubtitle;

  /// Window for recent posts with this tag at one location
  ///
  /// In en, this message translates to:
  /// **'Past 2 months at {location}'**
  String postTagDetailRecentSubtitleAt(String location);

  /// Empty state when a post tag has no past posts
  ///
  /// In en, this message translates to:
  /// **'No dated posts with this tag in the past 2 months.'**
  String get postTagDetailRecentEmpty;

  /// How many posts or speakers are hidden below the preview
  ///
  /// In en, this message translates to:
  /// **'And {count} more'**
  String postTagDetailAndMore(int count);

  /// Section title for people who spoke at posts with this tag
  ///
  /// In en, this message translates to:
  /// **'Speakers'**
  String get postTagDetailSpeakersTitle;

  /// Window for speakers on a post tag
  ///
  /// In en, this message translates to:
  /// **'From the past 2 months'**
  String get postTagDetailSpeakersSubtitle;

  /// Window for speakers on a post tag at one location
  ///
  /// In en, this message translates to:
  /// **'From the past 2 months at {location}'**
  String postTagDetailSpeakersSubtitleAt(String location);

  /// How many recent posts a speaker appeared on
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post} other{{count} posts}}'**
  String postTagDetailSpeakerPosts(int count);

  /// Empty state when a post tag has no dated posts in the activity window
  ///
  /// In en, this message translates to:
  /// **'No dated posts with this tag in this window.'**
  String get postTagDetailEmpty;

  /// Dated post count for one location on a post tag
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event} other{{count} events}}'**
  String postTagDetailEvents(int count);

  /// Attendance total for one location on a post tag
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attended} other{{count} attended}}'**
  String postTagDetailAttendance(int count);

  /// Status while a post tag's location totals are loading
  ///
  /// In en, this message translates to:
  /// **'Loading tag activity…'**
  String get postTagDetailLoading;

  /// Error title when a post tag's location totals fail to load
  ///
  /// In en, this message translates to:
  /// **'Could not load tag activity'**
  String get postTagDetailLoadError;

  /// Shown when a post tag was removed before its page finished opening
  ///
  /// In en, this message translates to:
  /// **'This post tag is no longer available.'**
  String get postTagDetailUnavailable;

  /// Title for the admin page that manages volunteer location definitions
  ///
  /// In en, this message translates to:
  /// **'Manage Locations'**
  String get manageUserLocationsTitle;

  /// Action to create a new volunteer location
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get manageUserLocationsAdd;

  /// Empty state on the manage locations page
  ///
  /// In en, this message translates to:
  /// **'No locations yet. Add places like Belfast, Portadown, or North Coast.'**
  String get manageUserLocationsEmpty;

  /// Button to seed default volunteer locations
  ///
  /// In en, this message translates to:
  /// **'Add starter locations'**
  String get manageUserLocationsSeedDefaults;

  /// Status label for an active location
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get manageUserLocationsActive;

  /// Status label for a deactivated location
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get manageUserLocationsInactive;

  /// Reorder a location higher in the list
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get manageUserLocationsMoveUp;

  /// Reorder a location lower in the list
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get manageUserLocationsMoveDown;

  /// Edit an existing location
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get manageUserLocationsEdit;

  /// Deactivate a location so it cannot be assigned
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get manageUserLocationsDeactivate;

  /// Reactivate a deactivated location
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get manageUserLocationsActivate;

  /// Delete a location definition
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get manageUserLocationsDelete;

  /// Label for the location name field
  ///
  /// In en, this message translates to:
  /// **'Location name'**
  String get manageUserLocationsNameLabel;

  /// Create a new location
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get manageUserLocationsCreate;

  /// Confirmation before deleting a location
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String manageUserLocationsDeleteConfirm(String name);

  /// Error when trying to delete a location that is still assigned
  ///
  /// In en, this message translates to:
  /// **'Cannot delete — {count} people still have this location. Deactivate it instead.'**
  String manageUserLocationsDeleteBlocked(int count);

  /// Error when creating or renaming to a duplicate location name
  ///
  /// In en, this message translates to:
  /// **'A location named \"{name}\" already exists.'**
  String manageUserLocationsDuplicate(String name);

  /// Personal home admin menu item for managing locations
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get manageUserLocationsMenuTitle;

  /// Personal home admin menu subtitle for managing locations
  ///
  /// In en, this message translates to:
  /// **'Names and cover photos'**
  String get manageUserLocationsMenuSubtitle;

  /// Menu item and section title for a location photo gallery
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get manageUserLocationsPhotos;

  /// Hint under the location photos section
  ///
  /// In en, this message translates to:
  /// **'Add photos for this place. The cover appears on the locations list and at the top of Who\'s Who when this location is selected.'**
  String get manageUserLocationsPhotosHint;

  /// Empty state for a location photo gallery
  ///
  /// In en, this message translates to:
  /// **'No photos yet.'**
  String get manageUserLocationsPhotosEmpty;

  /// Button to add a photo to a location
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get manageUserLocationsAddPhoto;

  /// Label for the location photo chosen as the cover
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get manageUserLocationsCoverPhoto;

  /// Hint on a location photo that is not the cover
  ///
  /// In en, this message translates to:
  /// **'Tap to set as cover'**
  String get manageUserLocationsSetAsCover;

  /// SnackBar when a video is added to a location
  ///
  /// In en, this message translates to:
  /// **'Locations only support images for now.'**
  String get manageUserLocationsPhotosImagesOnly;

  /// Tooltip for removing a location photo
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get manageUserLocationsRemovePhoto;

  /// Title shown for a location photo that has no caption
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get manageUserLocationsPhotoFallback;

  /// Empty state when tag filter returns no people
  ///
  /// In en, this message translates to:
  /// **'No people match the selected ministries'**
  String get volunteersEmptyTags;

  /// Title for the multi-select people picker page
  ///
  /// In en, this message translates to:
  /// **'Select people'**
  String get selectUsersTitle;

  /// Subtitle for the people picker refine sheet
  ///
  /// In en, this message translates to:
  /// **'Location and who is shown'**
  String get selectUsersFilterSheetSubtitle;

  /// People picker filter that shows only people already ticked
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selectUsersFilterSelected;

  /// Hint under the Selected chip on the people picker refine sheet
  ///
  /// In en, this message translates to:
  /// **'Only people you have already selected.'**
  String get selectUsersFilterSelectedHint;

  /// Empty state when the people picker is filtered to the current selection and nobody is ticked
  ///
  /// In en, this message translates to:
  /// **'No people selected yet'**
  String get selectUsersEmptySelected;

  /// Confirm button on the volunteer picker page
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get selectUsersDone;

  /// Selected member count on the volunteer picker page
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectUsersSelected(int count);

  /// Button on the people picker to merge roster members from cell groups
  ///
  /// In en, this message translates to:
  /// **'Add from cell group'**
  String get selectUsersAddFromCellGroup;

  /// Progress title while merging cell group roster members into selection
  ///
  /// In en, this message translates to:
  /// **'Adding from cell group…'**
  String get selectUsersAddingFromCellGroup;

  /// Select every person currently matching the active tag filter on the people picker
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectUsersSelectAll;

  /// Unselect every person currently matching the active tag filter on the people picker
  ///
  /// In en, this message translates to:
  /// **'Unselect all'**
  String get selectUsersUnselectAll;

  /// Select every visible person who shares this surname on the people picker
  ///
  /// In en, this message translates to:
  /// **'Select {surname}'**
  String selectUsersSelectSurname(String surname);

  /// Clear every visible person who shares this surname on the people picker
  ///
  /// In en, this message translates to:
  /// **'Unselect {surname}'**
  String selectUsersUnselectSurname(String surname);

  /// Selected count on a catalog tag/group picker page
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectCatalogSelected(int count);

  /// Empty state when catalog picker filters hide every item
  ///
  /// In en, this message translates to:
  /// **'No matches for your search or filters.'**
  String get selectCatalogNoResults;

  /// Button to open the volunteer picker from schedule assignment
  ///
  /// In en, this message translates to:
  /// **'Manage members'**
  String get selectUsersManageMembers;

  /// Title for the contributor multi-select picker page
  ///
  /// In en, this message translates to:
  /// **'Select contributors'**
  String get selectUsersContributorsTitle;

  /// Button to open the contributor picker
  ///
  /// In en, this message translates to:
  /// **'Manage contributors'**
  String get selectUsersManageContributors;

  /// Button offered when picker search finds no matching volunteer
  ///
  /// In en, this message translates to:
  /// **'Create placeholder'**
  String get selectUsersCreatePlaceholder;

  /// Dialog title for creating a placeholder volunteer profile
  ///
  /// In en, this message translates to:
  /// **'Create placeholder'**
  String get selectUsersCreatePlaceholderTitle;

  /// Explains placeholder create from the user picker
  ///
  /// In en, this message translates to:
  /// **'Create a temporary profile with no login. You can link their account later after they register.'**
  String get selectUsersCreatePlaceholderBody;

  /// Forename field label in placeholder create dialog
  ///
  /// In en, this message translates to:
  /// **'Forename'**
  String get selectUsersForename;

  /// Surname field label in placeholder create dialog
  ///
  /// In en, this message translates to:
  /// **'Surname'**
  String get selectUsersSurname;

  /// Confirm create placeholder in picker dialog
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get selectUsersCreate;

  /// Validation when placeholder create names are blank
  ///
  /// In en, this message translates to:
  /// **'Enter both forename and surname'**
  String get selectUsersNameRequired;

  /// Progress dialog title while creating a placeholder user
  ///
  /// In en, this message translates to:
  /// **'Creating placeholder'**
  String get selectUsersCreatingPlaceholder;

  /// Progress dialog subtitle while creating a placeholder user
  ///
  /// In en, this message translates to:
  /// **'Saving profile…'**
  String get selectUsersCreatingPlaceholderSubtitle;

  /// Error title when placeholder create fails
  ///
  /// In en, this message translates to:
  /// **'Could not create placeholder'**
  String get selectUsersCreatePlaceholderFailed;

  /// SnackBar after successful placeholder create from picker
  ///
  /// In en, this message translates to:
  /// **'Placeholder created and selected'**
  String get selectUsersPlaceholderCreated;

  /// Subtitle for placeholder users in the picker list
  ///
  /// In en, this message translates to:
  /// **'Placeholder · {location}'**
  String selectUsersPlaceholderSubtitle(String location);

  /// Filter chip to show only placeholder profiles in the people list
  ///
  /// In en, this message translates to:
  /// **'Placeholders'**
  String get volunteersShowPlaceholders;

  /// Filter toggle to include hidden and archived profiles in the people list (area admin)
  ///
  /// In en, this message translates to:
  /// **'Hidden & archived'**
  String get volunteersShowInactive;

  /// Volunteer profile status: visible in directory and pickers
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get volunteersStatusActive;

  /// Volunteer profile status: hidden from directory and new assignments
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get volunteersStatusHidden;

  /// Volunteer profile status: retired profile, hidden like hidden
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get volunteersStatusArchived;

  /// Label for volunteer profile status dropdown on edit user
  ///
  /// In en, this message translates to:
  /// **'Profile status'**
  String get volunteersStatusLabel;

  /// Helper text under profile status on edit user
  ///
  /// In en, this message translates to:
  /// **'Hidden and archived profiles stay out of People and new assignments. Past events still show their name. They cannot sign in.'**
  String get volunteersStatusHelper;

  /// Button that copies the linked account email on edit user
  ///
  /// In en, this message translates to:
  /// **'Copy email'**
  String get editUserCopyEmail;

  /// Confirmation after copying a user's email on edit user
  ///
  /// In en, this message translates to:
  /// **'Email copied'**
  String get editUserEmailCopied;

  /// Title when an admin sets a volunteer to hidden or archived
  ///
  /// In en, this message translates to:
  /// **'Change profile status?'**
  String get volunteersStatusConfirmTitle;

  /// Body when an admin sets a volunteer to hidden or archived
  ///
  /// In en, this message translates to:
  /// **'They will be removed from People and pickers, cannot sign in, and leader/admin permissions will be cleared. Past events and attendance still show their name.'**
  String get volunteersStatusConfirmMessage;

  /// Banner on profile when status is hidden
  ///
  /// In en, this message translates to:
  /// **'This profile is hidden from the directory'**
  String get volunteersInactiveProfileBanner;

  /// Banner on profile when status is archived
  ///
  /// In en, this message translates to:
  /// **'This profile is archived'**
  String get volunteersArchivedProfileBanner;

  /// Error when signing in with a hidden or archived volunteer profile
  ///
  /// In en, this message translates to:
  /// **'Your volunteer profile is no longer active. Please contact an admin if you think this is a mistake.'**
  String get volunteersLoginInactive;

  /// Empty state when show-inactive filter is on but none match
  ///
  /// In en, this message translates to:
  /// **'No hidden or archived profiles to show'**
  String get volunteersEmptyInactive;

  /// Empty state when the placeholders filter returns no people
  ///
  /// In en, this message translates to:
  /// **'No placeholder profiles to show'**
  String get volunteersEmptyPlaceholders;

  /// Badge on placeholder volunteer cards
  ///
  /// In en, this message translates to:
  /// **'Placeholder'**
  String get volunteersPlaceholderBadge;

  /// Label before sort mode chips on the people list
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get volunteersSortLabel;

  /// Sort people by surname
  ///
  /// In en, this message translates to:
  /// **'Surname'**
  String get volunteersSortSurname;

  /// Sort people by primary ministry
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get volunteersSortTags;

  /// Filter chip to show people with the Leader permission
  ///
  /// In en, this message translates to:
  /// **'Leaders'**
  String get volunteersFilterLeaders;

  /// Filter chip to show people who are area admins
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get volunteersFilterAdmins;

  /// Filter chip to show people who lead a cell group
  ///
  /// In en, this message translates to:
  /// **'CG Leaders'**
  String get volunteersFilterCellGroupLeaders;

  /// Empty state when a role filter returns no people
  ///
  /// In en, this message translates to:
  /// **'No people match the selected roles'**
  String get volunteersEmptyRoles;

  /// Button that opens the volunteer tag filter sheet
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get volunteersFilterTags;

  /// Tag filter button when one or more tags are selected
  ///
  /// In en, this message translates to:
  /// **'Ministry ({count})'**
  String volunteersFilterTagsCount(int count);

  /// Title for the volunteer tag filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Filter by ministry'**
  String get volunteersFilterTagsSheetTitle;

  /// Subtitle for the volunteer tag filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Show people in any of these ministries'**
  String get volunteersFilterTagsSheetSubtitle;

  /// Tooltip for the people directory sort menu in the app bar
  ///
  /// In en, this message translates to:
  /// **'Sort people'**
  String get volunteersSortTooltip;

  /// App bar tooltip for the people directory filter button
  ///
  /// In en, this message translates to:
  /// **'Refine & sort'**
  String get volunteersFilterTooltip;

  /// Title for the people directory filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Refine & sort'**
  String get volunteersFilterSheetTitle;

  /// Subtitle for the people directory filter bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Location, who is shown, and sort'**
  String get volunteersFilterSheetSubtitle;

  /// Short hint under Hidden & archived in the people refine sheet
  ///
  /// In en, this message translates to:
  /// **'Include hidden and archived profiles'**
  String get volunteersShowInactiveSheetHint;

  /// Section label for Everyone, Serving, and Placeholders chips in people filters
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get volunteersFilterShowSection;

  /// Hint under Who's Who Show chips when Everyone is selected
  ///
  /// In en, this message translates to:
  /// **'Everyone at this location, including people who only follow updates.'**
  String get volunteersFilterAudienceHintEveryone;

  /// Hint under Who's Who Show chips when only Placeholders is selected
  ///
  /// In en, this message translates to:
  /// **'Names added before that person has signed in.'**
  String get volunteersFilterAudienceHintPlaceholders;

  /// Hint under Who's Who Show chips when Serving and Placeholders are both selected
  ///
  /// In en, this message translates to:
  /// **'Serving members and placeholders. People who only follow updates stay off this list.'**
  String get volunteersFilterAudienceHintBoth;

  /// Empty state when Serving and Placeholders are both on and nobody matches
  ///
  /// In en, this message translates to:
  /// **'No serving members or placeholders to show'**
  String get volunteersEmptyServingAndPlaceholders;

  /// Section label for location chips in the people directory filter sheet
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get volunteersFilterLocationSection;

  /// Helper under the Serving toggle in people filters
  ///
  /// In en, this message translates to:
  /// **'People who serve in a ministry or lead groups'**
  String get volunteersFilterServingSubtitle;

  /// Section label for role filters in the people directory
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get volunteersFilterRolesSection;

  /// Section label for ministry filters in the people directory
  ///
  /// In en, this message translates to:
  /// **'Ministry'**
  String get volunteersFilterTeamsSection;

  /// Count label above the people directory list
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String volunteersShowingCount(int count);

  /// Short intro on the people directory
  ///
  /// In en, this message translates to:
  /// **'Browse leaders and ministry members in the church family.'**
  String get volunteersDirectoryIntro;

  /// Resets people directory filters to defaults
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get volunteersClearFilters;

  /// Banner listing active people directory filters
  ///
  /// In en, this message translates to:
  /// **'Showing: {parts}'**
  String volunteersShowing(String parts);

  /// Section label for linking a post or template to cell groups
  ///
  /// In en, this message translates to:
  /// **'Cell groups'**
  String get cellGroupsAssignLabel;

  /// Hint under the cell group picker on post edit
  ///
  /// In en, this message translates to:
  /// **'Link this meeting to one or more cell groups (joint sessions allowed)'**
  String get cellGroupsAssignHint;

  /// Empty state when no cell groups exist for assignment
  ///
  /// In en, this message translates to:
  /// **'No active cell groups yet. Area admins can create them in the Cell Groups section.'**
  String get cellGroupsNoneAvailable;

  /// Summary when a post is not linked to any cell groups
  ///
  /// In en, this message translates to:
  /// **'No cell groups selected'**
  String get cellGroupsNoneSelected;

  /// Opens the searchable cell group picker
  ///
  /// In en, this message translates to:
  /// **'Manage cell groups'**
  String get cellGroupsManage;

  /// Title for the full-screen cell group picker
  ///
  /// In en, this message translates to:
  /// **'Select cell groups'**
  String get cellGroupsSelectTitle;

  /// Search hint on the cell group picker
  ///
  /// In en, this message translates to:
  /// **'Search cell groups...'**
  String get cellGroupsSearchHint;

  /// Main nav / home title for the Cell Groups section
  ///
  /// In en, this message translates to:
  /// **'Cell Groups'**
  String get cellGroupsSectionTitle;

  /// Cell Groups section tab: teaching / overview content
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get cellGroupsTabOverview;

  /// Cell Groups section tab: catalogue list of groups
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get cellGroupsTabGroups;

  /// Headline on the Cell Groups overview tab
  ///
  /// In en, this message translates to:
  /// **'Life in small groups'**
  String get cellGroupsOverviewHeadline;

  /// Short intro blurb on the Cell Groups overview tab
  ///
  /// In en, this message translates to:
  /// **'Small gatherings outside the main service — Bible study, care, prayer, and discipleship, usually in homes.'**
  String get cellGroupsOverviewIntro;

  /// Expansion title under primary CG overview activity tiles for secondary metrics and the chart
  ///
  /// In en, this message translates to:
  /// **'More activity'**
  String get cellGroupsActivityMore;

  /// Title above the verse card on CG overview
  ///
  /// In en, this message translates to:
  /// **'Scripture'**
  String get cellGroupsOverviewVerseTitle;

  /// Bible reference for CG overview scripture card
  ///
  /// In en, this message translates to:
  /// **'Acts 2:42, 46–47'**
  String get cellGroupsOverviewVerseReference;

  /// Verse body for CG overview scripture card
  ///
  /// In en, this message translates to:
  /// **'\"They devoted themselves to the apostles’ teaching and to fellowship, to the breaking of bread and to prayer… They continued to meet together… And the Lord added to their number daily those who were being saved.\"'**
  String get cellGroupsOverviewVerseBody;

  /// Placeholder label where overview hero image will go
  ///
  /// In en, this message translates to:
  /// **'Image coming soon'**
  String get cellGroupsOverviewImagePlaceholder;

  /// Title of the Cell Groups overview teaching card
  ///
  /// In en, this message translates to:
  /// **'What a meeting is like'**
  String get cellGroupsMeetingLikeTitle;

  /// First point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Bible study'**
  String get cellGroupsMeetingLikeBibleTitle;

  /// Body for the Bible study point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Read and talk through Scripture together'**
  String get cellGroupsMeetingLikeBibleBody;

  /// Second point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Care and prayer'**
  String get cellGroupsMeetingLikeCareTitle;

  /// Body for the care and prayer point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Look after one another and pray'**
  String get cellGroupsMeetingLikeCareBody;

  /// Third point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Fellowship'**
  String get cellGroupsMeetingLikeFellowshipTitle;

  /// Body for the fellowship point on the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Share life in a small gathering, often in a home'**
  String get cellGroupsMeetingLikeFellowshipBody;

  /// Title of the Cell Groups overview find card
  ///
  /// In en, this message translates to:
  /// **'Find a group'**
  String get cellGroupsFindTitle;

  /// Quiet hint under Browse on the Cell Groups overview (search lives on the Groups tab)
  ///
  /// In en, this message translates to:
  /// **'See active groups in the catalogue.'**
  String get cellGroupsFindHint;

  /// Button that opens the Groups tab from the Cell Groups overview
  ///
  /// In en, this message translates to:
  /// **'Browse groups'**
  String get cellGroupsFindBrowse;

  /// Heading above the signed-in person's cell groups on the overview
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your group} other{Your groups}}'**
  String cellGroupsFindMembershipHeading(int count);

  /// Title for the Cell Groups overview activity card, shown to people who serve
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get cellGroupsActivityTitle;

  /// Subtitle under the Cell Groups overview activity card
  ///
  /// In en, this message translates to:
  /// **'Meetings linked to cell groups'**
  String get cellGroupsActivitySubtitle;

  /// Primary metric: CG meetings in the past 3 weeks
  ///
  /// In en, this message translates to:
  /// **'Recent meetings'**
  String get cellGroupsActivityPastMeetings;

  /// Hint under the past meetings count
  ///
  /// In en, this message translates to:
  /// **'Past 3 weeks'**
  String get cellGroupsActivityPastMeetingsHint;

  /// Primary metric: sum of attendees for past-window CG meetings
  ///
  /// In en, this message translates to:
  /// **'Attendees'**
  String get cellGroupsActivityPastAttendees;

  /// Hint under the past attendees total
  ///
  /// In en, this message translates to:
  /// **'Checked in · past 3 weeks'**
  String get cellGroupsActivityPastAttendeesHint;

  /// Primary metric: CG meetings in the coming week including today
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get cellGroupsActivityUpcoming;

  /// Hint under the upcoming meetings count
  ///
  /// In en, this message translates to:
  /// **'Today + next 6 days'**
  String get cellGroupsActivityUpcomingHint;

  /// Secondary metric label for active cell group count
  ///
  /// In en, this message translates to:
  /// **'Active groups'**
  String get cellGroupsActivityActiveGroupsLabel;

  /// Secondary metric label for total MemberCount across active groups
  ///
  /// In en, this message translates to:
  /// **'Members in active groups'**
  String get cellGroupsActivityTotalMembersLabel;

  /// Secondary metric label for distinct groups with a past-window meeting
  ///
  /// In en, this message translates to:
  /// **'Groups that met · past 3 weeks'**
  String get cellGroupsActivityGroupsMetLabel;

  /// Secondary metric label shown when some groups are paused
  ///
  /// In en, this message translates to:
  /// **'Paused groups'**
  String get cellGroupsActivityPausedGroupsLabel;

  /// Secondary metric label for average attendees per past meeting
  ///
  /// In en, this message translates to:
  /// **'Avg attendance · past 3 weeks'**
  String get cellGroupsActivityAvgAttendanceLabel;

  /// Error message when activity stats fail to load
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load activity right now.'**
  String get cellGroupsActivityLoadError;

  /// Retry button for activity stats load failure
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get cellGroupsActivityRetry;

  /// Filter chip label for attendance sum on activity trend charts
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get activityTrendMetricAttendance;

  /// Hint under metric chips on weekly activity line charts
  ///
  /// In en, this message translates to:
  /// **'Weekly · last 3 months'**
  String get activityTrendWeeklyHint;

  /// Empty state when weekly activity chart has no data
  ///
  /// In en, this message translates to:
  /// **'No activity in this period.'**
  String get activityTrendEmpty;

  /// Title for church hub weekly activity line chart
  ///
  /// In en, this message translates to:
  /// **'Activity over time'**
  String get churchHubActivityTrendTitle;

  /// Subtitle for church hub weekly activity line chart
  ///
  /// In en, this message translates to:
  /// **'Bulletin posts at this location'**
  String get churchHubActivityTrendSubtitle;

  /// Count metric chip on church hub activity chart
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get churchHubActivityTrendMetricPosts;

  /// Title for the Cell Groups overview weekly activity chart
  ///
  /// In en, this message translates to:
  /// **'Meetings over time'**
  String get cellGroupsActivityTrendTitle;

  /// Subtitle for the Cell Groups overview weekly activity chart
  ///
  /// In en, this message translates to:
  /// **'Cell group meetings linked on the bulletin'**
  String get cellGroupsActivityTrendSubtitle;

  /// Count metric chip on cell groups activity chart
  ///
  /// In en, this message translates to:
  /// **'Meetings'**
  String get cellGroupsActivityTrendMetricMeetings;

  /// Section title for per-group activity on cell group detail
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get cellGroupsDetailActivityTitle;

  /// Chart title on cell group detail activity card
  ///
  /// In en, this message translates to:
  /// **'Meetings over time'**
  String get cellGroupsDetailActivityTrendTitle;

  /// Chart subtitle on cell group detail activity card
  ///
  /// In en, this message translates to:
  /// **'Bulletin posts linked to this group'**
  String get cellGroupsDetailActivityTrendSubtitle;

  /// Empty state on the Cell Groups list
  ///
  /// In en, this message translates to:
  /// **'No cell groups yet.'**
  String get cellGroupsEmpty;

  /// Empty state when the Groups list is filtered to a church location
  ///
  /// In en, this message translates to:
  /// **'No cell groups at {location} yet.'**
  String cellGroupsEmptyLocation(String location);

  /// App bar title for the Groups catalogue filtered to one church location
  ///
  /// In en, this message translates to:
  /// **'{location} cell groups'**
  String cellGroupsAtLocationTitle(String location);

  /// FAB / action to create a cell group (area admin)
  ///
  /// In en, this message translates to:
  /// **'New cell group'**
  String get cellGroupsCreate;

  /// Action to edit a cell group profile
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get cellGroupsEdit;

  /// Action to manage cell group members (UI: Cell Members, not Roster)
  ///
  /// In en, this message translates to:
  /// **'Manage cell members'**
  String get cellGroupsManageRoster;

  /// Section title for linked bulletin posts on CG detail
  ///
  /// In en, this message translates to:
  /// **'Recent meetings'**
  String get cellGroupsMeetingTrail;

  /// Empty state for CG meeting trail
  ///
  /// In en, this message translates to:
  /// **'No linked meeting posts yet.'**
  String get cellGroupsMeetingTrailEmpty;

  /// Starts a new meeting post from the cell group page
  ///
  /// In en, this message translates to:
  /// **'Add meeting'**
  String get cellGroupsAddMeeting;

  /// Area-admin action when the group has no parent post or meeting template yet
  ///
  /// In en, this message translates to:
  /// **'Set up meeting posts'**
  String get cellGroupsSetupMeetingPosts;

  /// Caption under Recent meetings naming the period parent
  ///
  /// In en, this message translates to:
  /// **'Adds a meeting under {title}'**
  String cellGroupsMeetingParentCaption(String title);

  /// Shown when the stored parent post id no longer exists
  ///
  /// In en, this message translates to:
  /// **'The parent post for new meetings could not be found.'**
  String get cellGroupsMeetingParentMissing;

  /// Shown when the stored parent is no longer marked as a period parent
  ///
  /// In en, this message translates to:
  /// **'That parent post is no longer a period parent.'**
  String get cellGroupsMeetingParentNotPeriod;

  /// Shown when the parent post title fetch fails
  ///
  /// In en, this message translates to:
  /// **'The parent post title could not be loaded.'**
  String get cellGroupsMeetingParentLookupFailed;

  /// Shown on the edit form when a stored title cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'Could not look this up. Try again.'**
  String get cellGroupsMeetingLookupFailed;

  /// Alert when Add meeting cannot load the stored template
  ///
  /// In en, this message translates to:
  /// **'The meeting template for this group could not be found. An area admin can choose another on the group.'**
  String get cellGroupsMeetingTemplateMissing;

  /// Progress title while verifying parent post and template
  ///
  /// In en, this message translates to:
  /// **'Checking the meeting setup…'**
  String get cellGroupsAddMeetingChecking;

  /// Section title on the edit cell group page
  ///
  /// In en, this message translates to:
  /// **'Meeting posts'**
  String get cellGroupsMeetingPostsTitle;

  /// Explains the parent post and template fields
  ///
  /// In en, this message translates to:
  /// **'Leaders can add a meeting from this group\'s page when both are set.'**
  String get cellGroupsMeetingPostsHelper;

  /// Field label for the current period parent
  ///
  /// In en, this message translates to:
  /// **'Parent post'**
  String get cellGroupsMeetingParentLabel;

  /// Helper for the parent post field
  ///
  /// In en, this message translates to:
  /// **'New meetings are filed under this period parent.'**
  String get cellGroupsMeetingParentHelper;

  /// Empty value for the parent post field
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get cellGroupsMeetingParentNotSet;

  /// Alert title when the chosen parent cannot be used
  ///
  /// In en, this message translates to:
  /// **'Parent post'**
  String get cellGroupsMeetingParentInvalidTitle;

  /// Field label and picker title for the meeting template
  ///
  /// In en, this message translates to:
  /// **'Meeting template'**
  String get cellGroupsMeetingTemplateLabel;

  /// Helper for the meeting template field
  ///
  /// In en, this message translates to:
  /// **'New meetings use this template. Link this group on the template so they also appear when someone starts from the template.'**
  String get cellGroupsMeetingTemplateHelper;

  /// Empty value for the meeting template field
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get cellGroupsMeetingTemplateNotSet;

  /// Alert title when the chosen template cannot be used
  ///
  /// In en, this message translates to:
  /// **'Meeting template'**
  String get cellGroupsMeetingTemplateInvalidTitle;

  /// Alert when the stored or chosen template is missing
  ///
  /// In en, this message translates to:
  /// **'That meeting template could not be found.'**
  String get cellGroupsMeetingTemplateInvalid;

  /// Placeholder while a stored parent or template title is loading
  ///
  /// In en, this message translates to:
  /// **'Looking up…'**
  String get cellGroupsMeetingLookingUp;

  /// Confirm title when the template does not list this cell group
  ///
  /// In en, this message translates to:
  /// **'Template is not linked to this group'**
  String get cellGroupsMeetingTemplateUnlinkedTitle;

  /// Confirm body when saving a template that does not list this group
  ///
  /// In en, this message translates to:
  /// **'Meetings added from this group will still show in Recent meetings. Meetings started from the template elsewhere will not, until the template lists this group.'**
  String get cellGroupsMeetingTemplateUnlinkedBody;

  /// Access denied on the meeting template picker
  ///
  /// In en, this message translates to:
  /// **'Only area admins can choose a meeting template.'**
  String get cellGroupsMeetingTemplateDenied;

  /// Progress message on the meeting template picker
  ///
  /// In en, this message translates to:
  /// **'Loading templates…'**
  String get cellGroupsMeetingTemplateLoading;

  /// Error title on the meeting template picker
  ///
  /// In en, this message translates to:
  /// **'Could not load templates'**
  String get cellGroupsMeetingTemplateLoadFailed;

  /// Search hint on the meeting template picker
  ///
  /// In en, this message translates to:
  /// **'Search templates'**
  String get cellGroupsMeetingTemplateSearch;

  /// Subtitle for clearing the meeting template
  ///
  /// In en, this message translates to:
  /// **'New meetings will not use a template'**
  String get cellGroupsMeetingTemplateClearHint;

  /// Empty search on the meeting template picker
  ///
  /// In en, this message translates to:
  /// **'No templates match.'**
  String get cellGroupsMeetingTemplateEmpty;

  /// Badge when a template already lists this cell group
  ///
  /// In en, this message translates to:
  /// **'Linked to this group'**
  String get cellGroupsMeetingTemplateLinked;

  /// Confirms a cell group picker
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cellGroupsPickerDone;

  /// Clears the parent post or meeting template
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get cellGroupsMeetingClear;

  /// Member count shown to signed-in users
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String cellGroupsMemberCount(int count);

  /// Label for leaders list on CG detail
  ///
  /// In en, this message translates to:
  /// **'Leaders'**
  String get cellGroupsLeadersLabel;

  /// Section title for CG members on detail (UI label; code/Firestore may still say roster)
  ///
  /// In en, this message translates to:
  /// **'Regular members'**
  String get cellGroupsRosterTitle;

  /// Button to open user picker for roster
  ///
  /// In en, this message translates to:
  /// **'Add members'**
  String get cellGroupsAddMembers;

  /// Hint under Add members: use picker / Create placeholder
  ///
  /// In en, this message translates to:
  /// **'Search for someone, or create a temporary profile if they are not listed.'**
  String get cellGroupsRosterAddHint;

  /// Cell group status: active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get cellGroupsStatusActive;

  /// Cell group status: paused
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get cellGroupsStatusPaused;

  /// Cell group status: archived
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get cellGroupsStatusArchived;

  /// Hint on CG detail for guests
  ///
  /// In en, this message translates to:
  /// **'Sign in to see more details about this group.'**
  String get cellGroupsGuestSignInHint;

  /// Section title for CG summary / cadence on detail
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get cellGroupsAboutTitle;

  /// Section title for cell group photo gallery
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get cellGroupsPhotosTitle;

  /// Helper under Photos on edit cell group
  ///
  /// In en, this message translates to:
  /// **'Add a wide group photo as the cover for the detail page. Catalogue tiles still show the first leader’s portrait.'**
  String get cellGroupsPhotosHint;

  /// Empty state when editing CG photos
  ///
  /// In en, this message translates to:
  /// **'No photos yet.'**
  String get cellGroupsPhotosEmpty;

  /// Button to add a cell group photo
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get cellGroupsAddPhoto;

  /// Badge / label for the key graphic on a cell group
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get cellGroupsCoverPhoto;

  /// Hint on a non-cover photo in CG edit
  ///
  /// In en, this message translates to:
  /// **'Tap to set as cover'**
  String get cellGroupsSetAsCover;

  /// SnackBar when a video is added to a cell group
  ///
  /// In en, this message translates to:
  /// **'Cell groups only support images for now.'**
  String get cellGroupsPhotosImagesOnly;

  /// Label for cell group name on create/edit
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cellGroupsNameLabel;

  /// Placeholder example for cell group name
  ///
  /// In en, this message translates to:
  /// **'e.g. Young Adults'**
  String get cellGroupsNameHint;

  /// Helper under cell group name field
  ///
  /// In en, this message translates to:
  /// **'The public title on the Groups list and the group page.'**
  String get cellGroupsNameHelper;

  /// Validation when cell group name is empty
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get cellGroupsNameRequired;

  /// Label for cell group summary on create/edit
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get cellGroupsSummaryLabel;

  /// Placeholder for cell group summary
  ///
  /// In en, this message translates to:
  /// **'Who this group is for, and what you usually do'**
  String get cellGroupsSummaryHint;

  /// Helper under cell group summary field
  ///
  /// In en, this message translates to:
  /// **'Shown on the catalogue card and in About.'**
  String get cellGroupsSummaryHelper;

  /// Label for church-area location on create/edit cell group
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get cellGroupsLocationLabel;

  /// Helper under cell group location dropdown
  ///
  /// In en, this message translates to:
  /// **'Church area this group belongs to (Belfast, Portadown, or North Coast).'**
  String get cellGroupsLocationHelper;

  /// Label for optional UK postcode on create/edit cell group
  ///
  /// In en, this message translates to:
  /// **'Postcode'**
  String get cellGroupsPostcodeLabel;

  /// Placeholder example for cell group postcode or outcode
  ///
  /// In en, this message translates to:
  /// **'e.g. BT37 or BT37 0AB'**
  String get cellGroupsPostcodeHint;

  /// Helper under optional cell group postcode field
  ///
  /// In en, this message translates to:
  /// **'Optional. A full postcode or just the first half (BT37) is public and used to find the nearest group. Leave blank to stay off the map.'**
  String get cellGroupsPostcodeHelper;

  /// Validation when cell group postcode is not a full postcode or outcode
  ///
  /// In en, this message translates to:
  /// **'Enter a UK postcode or area code (e.g. BT37), or leave this blank.'**
  String get cellGroupsPostcodeInvalid;

  /// Error when postcodes.io lookup fails on save
  ///
  /// In en, this message translates to:
  /// **'Could not check that postcode. Check it and try again.'**
  String get cellGroupsPostcodeLookupFailed;

  /// Hint on the Groups tab search field
  ///
  /// In en, this message translates to:
  /// **'Search by name or postcode'**
  String get cellGroupsListSearchHint;

  /// Empty-state title when nearest search postcode is invalid
  ///
  /// In en, this message translates to:
  /// **'Not a valid postcode'**
  String get cellGroupsSearchInvalidPostcodeTitle;

  /// Empty-state body when nearest search postcode is invalid
  ///
  /// In en, this message translates to:
  /// **'Try a full UK postcode such as BT9 6AB, or an area code such as BT9.'**
  String get cellGroupsSearchInvalidPostcodeBody;

  /// Empty-state title when no groups have a postcode pin
  ///
  /// In en, this message translates to:
  /// **'No groups near that postcode'**
  String get cellGroupsSearchNoNearbyTitle;

  /// Empty-state body when nearest search has no opted-in groups
  ///
  /// In en, this message translates to:
  /// **'Only groups that have added a postcode can appear in nearest results. Search by name, or browse the full list.'**
  String get cellGroupsSearchNoNearbyBody;

  /// Empty-state title when name search has no matches
  ///
  /// In en, this message translates to:
  /// **'No matching groups'**
  String get cellGroupsSearchNoNameMatchesTitle;

  /// Empty-state body when name search has no matches
  ///
  /// In en, this message translates to:
  /// **'Try another name, or enter a postcode to see the nearest groups.'**
  String get cellGroupsSearchNoNameMatchesBody;

  /// Empty-state title when postcodes.io fails on Groups search
  ///
  /// In en, this message translates to:
  /// **'Could not look up that postcode'**
  String get cellGroupsSearchLookupFailedTitle;

  /// Empty-state body when postcodes.io fails on Groups search
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get cellGroupsSearchLookupFailedBody;

  /// Distance from the seeker's postcode to a cell group
  ///
  /// In en, this message translates to:
  /// **'{miles} miles'**
  String cellGroupsDistanceMiles(String miles);

  /// Distance label when a cell group is under 0.1 miles away
  ///
  /// In en, this message translates to:
  /// **'< 0.1 miles'**
  String get cellGroupsDistanceUnderPointOne;

  /// Card title for location, postcode, weekday, and time on edit cell group
  ///
  /// In en, this message translates to:
  /// **'When and where'**
  String get cellGroupsEditorWhenWhereTitle;

  /// One helper under the When and where section on edit cell group
  ///
  /// In en, this message translates to:
  /// **'Church area and usual meeting time. An optional postcode (or BT37) places the group on the map.'**
  String get cellGroupsEditorWhenWhereHelper;

  /// Shown when a cell group leader profile cannot be found
  ///
  /// In en, this message translates to:
  /// **'Unknown leader'**
  String get cellGroupsUnknownLeader;

  /// Tooltip to remove a photo or leader while editing a cell group
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cellGroupsRemove;

  /// Label for usual meeting weekday on create/edit
  ///
  /// In en, this message translates to:
  /// **'Meeting weekday'**
  String get cellGroupsWeekdayLabel;

  /// Helper under cell group weekday dropdown
  ///
  /// In en, this message translates to:
  /// **'Usual day this group meets. Leave unset if it varies.'**
  String get cellGroupsWeekdayHelper;

  /// Dropdown option when no meeting weekday is chosen
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get cellGroupsWeekdayNotSet;

  /// Label for usual meeting time on create/edit
  ///
  /// In en, this message translates to:
  /// **'Meeting time'**
  String get cellGroupsTimeLabel;

  /// Placeholder example for meeting time
  ///
  /// In en, this message translates to:
  /// **'e.g. 19:30'**
  String get cellGroupsTimeHint;

  /// Helper under cell group meeting time field
  ///
  /// In en, this message translates to:
  /// **'Usual start time, shown with the weekday on the Groups list.'**
  String get cellGroupsTimeHelper;

  /// Label for cell group status on create/edit
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cellGroupsStatusLabel;

  /// Helper under cell group status dropdown
  ///
  /// In en, this message translates to:
  /// **'Active groups appear in the catalogue. Paused groups stay listed as paused. Archived groups are hidden.'**
  String get cellGroupsStatusHelper;

  /// Helper under leaders on create/edit cell group
  ///
  /// In en, this message translates to:
  /// **'People who lead this group. Catalogue tiles use the first leader’s portrait.'**
  String get cellGroupsLeadersHint;

  /// Button to pick cell group leaders on the edit form
  ///
  /// In en, this message translates to:
  /// **'Manage leaders'**
  String get cellGroupsChooseLeaders;

  /// Title of the bulletin sort and filter sheet
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get bulletinSortFilterTitle;

  /// Subtitle of the bulletin sort and filter sheet
  ///
  /// In en, this message translates to:
  /// **'Choose how to organize your events'**
  String get bulletinSortFilterSubtitle;

  /// App bar tooltip for the bulletin sort and filter button
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get bulletinSortTooltip;

  /// Section label for bulletin sort order
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get bulletinSortSection;

  /// Default bulletin sort: today, then upcoming, then the rest
  ///
  /// In en, this message translates to:
  /// **'Relevancy'**
  String get bulletinSortRelevancy;

  /// Explains relevancy sort on the bulletin
  ///
  /// In en, this message translates to:
  /// **'Next few events, then recent past'**
  String get bulletinSortRelevancySubtitle;

  /// Bulletin sort: upcoming events by date, then recent past
  ///
  /// In en, this message translates to:
  /// **'Soonest first'**
  String get bulletinSortSoonest;

  /// Explains soonest-first sort
  ///
  /// In en, this message translates to:
  /// **'Upcoming events first, then recent past'**
  String get bulletinSortSoonestSubtitle;

  /// Bulletin sort: recent past first, then upcoming
  ///
  /// In en, this message translates to:
  /// **'Latest first'**
  String get bulletinSortLatest;

  /// Explains latest-first sort
  ///
  /// In en, this message translates to:
  /// **'Recent past first, then upcoming'**
  String get bulletinSortLatestSubtitle;

  /// Bulletin sort: newest create/edit activity first
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get bulletinSortRecent;

  /// Explains recently-updated sort
  ///
  /// In en, this message translates to:
  /// **'Newest creates and edits first'**
  String get bulletinSortRecentSubtitle;

  /// Section label for bulletin time and bookmark filters
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get bulletinShowSection;

  /// Time filter that does not hide past or upcoming posts
  ///
  /// In en, this message translates to:
  /// **'All posts'**
  String get bulletinShowAll;

  /// Filter the bulletin to upcoming events
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bulletinShowUpcoming;

  /// Filter the bulletin to past events
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get bulletinShowPast;

  /// Filter the bulletin to posts without an event date
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get bulletinShowUndated;

  /// Filter the bulletin to bookmarked posts
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bulletinShowBookmarks;

  /// Section label for bulletin location filter
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get bulletinLocationSection;

  /// Helper under bulletin location chips
  ///
  /// In en, this message translates to:
  /// **'Show posts for a specific place'**
  String get bulletinLocationSubtitle;

  /// Helper under bulletin content tag chips
  ///
  /// In en, this message translates to:
  /// **'Narrow the bulletin by content type'**
  String get bulletinTagsSubtitle;

  /// Banner listing the active bulletin sort and filters
  ///
  /// In en, this message translates to:
  /// **'Showing: {parts}'**
  String bulletinShowing(String parts);

  /// Clears bulletin sort and filters back to defaults
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get bulletinClearFilters;

  /// Empty state title when no bulletin posts match
  ///
  /// In en, this message translates to:
  /// **'No Events Found'**
  String get bulletinEmptyTitle;

  /// Empty state body when bulletin filters hide every post
  ///
  /// In en, this message translates to:
  /// **'There are no events matching your current filters.\nTry adjusting your sort or filters.'**
  String get bulletinEmptyBody;

  /// Button on the empty bulletin to open sort and filter
  ///
  /// In en, this message translates to:
  /// **'Change Filter'**
  String get bulletinChangeFilter;

  /// Title of the bookmarks help dialog
  ///
  /// In en, this message translates to:
  /// **'Bookmarked Posts'**
  String get bulletinBookmarksHelpTitle;

  /// Explains how bookmarks work on the bulletin
  ///
  /// In en, this message translates to:
  /// **'You will be notified of updates made to the posts you bookmark.\n\nTo bookmark a post, tap and hold on any event card.'**
  String get bulletinBookmarksHelpBody;

  /// Tooltip on the bookmarks help button
  ///
  /// In en, this message translates to:
  /// **'Learn about bookmarks'**
  String get bulletinBookmarksHelpTooltip;

  /// App bar title for the personal My Posts page
  ///
  /// In en, this message translates to:
  /// **'My Posts'**
  String get myPostsTitle;

  /// Help dialog title on My Posts
  ///
  /// In en, this message translates to:
  /// **'My Posts'**
  String get myPostsHelpTitle;

  /// Help dialog body explaining My Posts
  ///
  /// In en, this message translates to:
  /// **'Posts where you are the author or a contributor appear here — handy for finding posts you can edit.\n\nUse sort and filter to narrow by date, location, or tags. The list defaults to recently updated.'**
  String get myPostsHelpBody;

  /// Empty state when the user has no editable posts
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get myPostsEmptyTitle;

  /// Empty state body when My Posts has no involvements
  ///
  /// In en, this message translates to:
  /// **'When you create or contribute to a post, it will show up here.'**
  String get myPostsEmptyBody;

  /// Status while My Posts fetches involvement list
  ///
  /// In en, this message translates to:
  /// **'Loading posts…'**
  String get myPostsLoading;

  /// Step status while loading My Posts
  ///
  /// In en, this message translates to:
  /// **'Fetching posts…'**
  String get myPostsFetching;

  /// Step status while pruning stale My Posts entries
  ///
  /// In en, this message translates to:
  /// **'Cleaning up posts…'**
  String get myPostsCleaning;

  /// Final step status after My Posts load
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get myPostsDone;

  /// Error title when My Posts fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load posts'**
  String get myPostsLoadError;

  /// App bar fallback title for a church hub page
  ///
  /// In en, this message translates to:
  /// **'Church Info'**
  String get churchInfoPageTitle;

  /// Empty state when a church record cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'No church information found.'**
  String get churchInfoNotFound;

  /// Tooltip on the church hub edit button
  ///
  /// In en, this message translates to:
  /// **'Edit church info'**
  String get churchInfoEditTooltip;

  /// Error title when the church hub fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load church'**
  String get churchInfoLoadError;

  /// Button that opens the church maps URL
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get churchHubOpenMaps;

  /// Chip when a church has no linked location
  ///
  /// In en, this message translates to:
  /// **'Location not set'**
  String get churchHubLocationUnset;

  /// Hint on the church hub when location is missing
  ///
  /// In en, this message translates to:
  /// **'Set a location when editing to show posts, cell groups, and people for this church.'**
  String get churchHubSetLocationHint;

  /// Section title for church location snapshot counts
  ///
  /// In en, this message translates to:
  /// **'At this location'**
  String get churchHubSnapshotTitle;

  /// Count tile label for bulletin posts
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get churchHubPostsLabel;

  /// Hint under the posts count on a church hub
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get churchHubPostsHint;

  /// Count tile label for cell groups at the church location
  ///
  /// In en, this message translates to:
  /// **'Cell Groups'**
  String get churchHubCellGroupsLabel;

  /// Hint under the cell groups count on a church hub
  ///
  /// In en, this message translates to:
  /// **'Active and paused'**
  String get churchHubCellGroupsHint;

  /// Count tile label for registered people at the church location
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get churchHubPeopleLabel;

  /// Hint under the people count on a church hub
  ///
  /// In en, this message translates to:
  /// **'Profiles here'**
  String get churchHubPeopleHint;

  /// Heading above recent bulletin posts on a church hub
  ///
  /// In en, this message translates to:
  /// **'Recent posts'**
  String get churchHubRecentPosts;

  /// Heading above cell groups listed on a church hub
  ///
  /// In en, this message translates to:
  /// **'Cell Groups here'**
  String get churchHubCellGroupsHere;

  /// Empty state when the church location has no recent posts
  ///
  /// In en, this message translates to:
  /// **'No posts in the last 3 months.'**
  String get churchHubNoRecentPosts;

  /// Empty state when the church location has no cell groups
  ///
  /// In en, this message translates to:
  /// **'No cell groups at this location yet.'**
  String get churchHubNoCellGroups;

  /// Shown when the church hub truncates the recent posts list
  ///
  /// In en, this message translates to:
  /// **'And {count} more'**
  String churchHubMorePosts(int count);

  /// Opens the Groups catalogue filtered to this church location
  ///
  /// In en, this message translates to:
  /// **'View all {count} cell groups'**
  String churchHubViewAllCellGroups(int count);

  /// Error when the church hub snapshot query fails
  ///
  /// In en, this message translates to:
  /// **'Could not load location activity.'**
  String get churchHubStatsError;

  /// Retry loading church location snapshot
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get churchHubStatsRetry;

  /// Button on the church hub location card that opens location statistics
  ///
  /// In en, this message translates to:
  /// **'See statistics'**
  String get churchHubSeeStatistics;

  /// App bar title for the church location statistics page
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get churchLocationStatsTitle;

  /// Progress message while church location statistics load
  ///
  /// In en, this message translates to:
  /// **'Loading statistics…'**
  String get churchLocationStatsLoading;

  /// Section title for people at a church location
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get churchLocationStatsPeopleTitle;

  /// Section subtitle for people at a church location
  ///
  /// In en, this message translates to:
  /// **'Profiles at this location'**
  String get churchLocationStatsPeopleSubtitle;

  /// Empty state when a church location has no profiles
  ///
  /// In en, this message translates to:
  /// **'No profiles at this location yet.'**
  String get churchLocationStatsPeopleEmpty;

  /// Count tile for people at this location who are in a ministry
  ///
  /// In en, this message translates to:
  /// **'In a ministry'**
  String get churchLocationStatsInMinistry;

  /// Hint under the in-a-ministry count
  ///
  /// In en, this message translates to:
  /// **'At least one ministry'**
  String get churchLocationStatsInMinistryHint;

  /// Count tile for people at this location with no ministry
  ///
  /// In en, this message translates to:
  /// **'Not in a ministry'**
  String get churchLocationStatsNotInMinistry;

  /// Hint under the not-in-a-ministry count
  ///
  /// In en, this message translates to:
  /// **'No ministry listed'**
  String get churchLocationStatsNotInMinistryHint;

  /// Count tile for leaders at this church location
  ///
  /// In en, this message translates to:
  /// **'Leaders'**
  String get churchLocationStatsLeaders;

  /// Hint under the leaders count. Area admin counts as a leader.
  ///
  /// In en, this message translates to:
  /// **'Leader or area admin'**
  String get churchLocationStatsLeadersHint;

  /// Footnote under the ministry counts on location statistics
  ///
  /// In en, this message translates to:
  /// **'A person in more than one ministry is counted in each.'**
  String get churchLocationStatsMinistryHint;

  /// Count tile for the sum of cell group member counts at a location
  ///
  /// In en, this message translates to:
  /// **'Members listed'**
  String get churchLocationStatsMembersListed;

  /// Hint under the members listed count
  ///
  /// In en, this message translates to:
  /// **'Across these groups'**
  String get churchLocationStatsMembersListedHint;

  /// Count tile for average cell group size at a location
  ///
  /// In en, this message translates to:
  /// **'Average size'**
  String get churchLocationStatsAverageSize;

  /// Hint under the average cell group size
  ///
  /// In en, this message translates to:
  /// **'Members listed per group'**
  String get churchLocationStatsAverageSizeHint;

  /// Footnote under cell group member totals on location statistics
  ///
  /// In en, this message translates to:
  /// **'Someone in more than one group is counted in each.'**
  String get churchLocationStatsGroupsDoubleCount;

  /// Count tile for posts linked to a cell group
  ///
  /// In en, this message translates to:
  /// **'Cell group meetings'**
  String get churchLocationStatsMeetings;

  /// Hint under the cell group meetings count
  ///
  /// In en, this message translates to:
  /// **'Posts linked to a group'**
  String get churchLocationStatsMeetingsHint;

  /// Count tile for posts not linked to a cell group
  ///
  /// In en, this message translates to:
  /// **'Other posts'**
  String get churchLocationStatsOtherPosts;

  /// Hint under the other posts count
  ///
  /// In en, this message translates to:
  /// **'Not linked to a group'**
  String get churchLocationStatsOtherPostsHint;

  /// Count tile for total attendance on location posts
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get churchLocationStatsAttendance;

  /// Hint under the attendance total
  ///
  /// In en, this message translates to:
  /// **'Total on these posts'**
  String get churchLocationStatsAttendanceHint;

  /// Count tile for average attendance on location posts
  ///
  /// In en, this message translates to:
  /// **'Average attendance'**
  String get churchLocationStatsAverageAttendance;

  /// Hint under the average attendance. Posts with no attendance still count.
  ///
  /// In en, this message translates to:
  /// **'Per post, including none recorded'**
  String get churchLocationStatsAverageAttendanceHint;

  /// Count tile for total interested count on location posts
  ///
  /// In en, this message translates to:
  /// **'Interested'**
  String get churchLocationStatsInterested;

  /// Hint under the interested total
  ///
  /// In en, this message translates to:
  /// **'Total on these posts'**
  String get churchLocationStatsInterestedHint;

  /// Row for posts at this location with no post tag
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get churchLocationStatsNoTag;

  /// Footnote under post tag counts on location statistics
  ///
  /// In en, this message translates to:
  /// **'A post with more than one tag is counted in each.'**
  String get churchLocationStatsPostTagHint;

  /// Posts card subtitle. The last 3 months and the 7-day upcoming window are separate.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months and the coming week'**
  String get churchLocationStatsPostsSubtitle;

  /// Heading for posts in the coming week on location statistics
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get churchLocationStatsUpcomingTitle;

  /// Count tile for posts in the coming week at this location
  ///
  /// In en, this message translates to:
  /// **'Upcoming posts'**
  String get churchLocationStatsUpcomingPosts;

  /// Same window as cell-group activity: today and the next 6 days
  ///
  /// In en, this message translates to:
  /// **'Today + next 6 days'**
  String get churchLocationStatsUpcomingPostsHint;

  /// Explains that upcoming posts stay out of the 90-day attendance average, and that today sits in both windows
  ///
  /// In en, this message translates to:
  /// **'Not added into the attendance average. A post today is also counted in the last 3 months.'**
  String get churchLocationStatsUpcomingFootnote;

  /// Chart subtitle on location statistics so the weekly chart is not read as the coming week
  ///
  /// In en, this message translates to:
  /// **'Last 3 months at this location'**
  String get churchLocationStatsTrendSubtitle;

  /// Count tile for distinct people across cell groups at this location
  ///
  /// In en, this message translates to:
  /// **'Different people'**
  String get churchLocationStatsUniquePeople;

  /// Hint under the distinct cell-group people count. Signed-in viewers only.
  ///
  /// In en, this message translates to:
  /// **'Each person once'**
  String get churchLocationStatsUniquePeopleHint;

  /// Section title for the church hub Quill overview
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get churchHubAboutTitle;

  /// Section title for extra church hub pages
  ///
  /// In en, this message translates to:
  /// **'More about this church'**
  String get churchHubPagesTitle;

  /// Empty state when a church hub has no nested pages
  ///
  /// In en, this message translates to:
  /// **'No extra pages yet.'**
  String get churchHubNoPages;

  /// Button for area admins to add a nested church page
  ///
  /// In en, this message translates to:
  /// **'Add page'**
  String get churchHubAddPage;

  /// Helper text on the add church page card
  ///
  /// In en, this message translates to:
  /// **'Add a page for getting here, Sunday service, or other details.'**
  String get churchHubAddPageDescription;

  /// Error when nested church pages fail to load
  ///
  /// In en, this message translates to:
  /// **'Could not load extra pages.'**
  String get churchHubPagesError;

  /// Retry loading nested church pages
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get churchHubPagesRetry;

  /// Heading for the pastors and church history section on a church hub
  ///
  /// In en, this message translates to:
  /// **'Pastors & History'**
  String get churchHubPastorsTitle;

  /// Heading for church planters and outreach history on an outreach hub
  ///
  /// In en, this message translates to:
  /// **'Planters & History'**
  String get churchHubPlantersTitle;

  /// Fallback label when a pastor user record cannot be resolved
  ///
  /// In en, this message translates to:
  /// **'Unknown pastor'**
  String get churchHubUnknownPastor;

  /// Fallback label when a church planter user cannot be resolved
  ///
  /// In en, this message translates to:
  /// **'Unknown planter'**
  String get churchHubUnknownPlanter;

  /// Dashboard card title for church location, address, and maps
  ///
  /// In en, this message translates to:
  /// **'Find us'**
  String get churchHubFindUsTitle;

  /// Dashboard card subtitle for the visit / find-us card
  ///
  /// In en, this message translates to:
  /// **'Location, address, and maps'**
  String get churchHubFindUsSubtitle;

  /// Dashboard card subtitle for the pastors and history card
  ///
  /// In en, this message translates to:
  /// **'The team and the story of this church'**
  String get churchHubPastorsSubtitle;

  /// Dashboard card subtitle for planters and history on an outreach
  ///
  /// In en, this message translates to:
  /// **'The team and the story of this outreach'**
  String get churchHubPlantersSubtitle;

  /// Button on the church hub pastors card that opens the pastors and history page
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get churchHubLearnAboutPastors;

  /// Button on the outreach hub that opens the planters and history write-up
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get churchHubLearnAboutPlanters;

  /// App bar title for the church pastors and history write-up page
  ///
  /// In en, this message translates to:
  /// **'Pastors & History'**
  String get churchPastorsPageTitle;

  /// App bar title for the outreach planters and history write-up page
  ///
  /// In en, this message translates to:
  /// **'Planters & History'**
  String get churchPlantersPageTitle;

  /// Label under the title when viewing an outreach hub
  ///
  /// In en, this message translates to:
  /// **'Outreach'**
  String get churchHubOutreachBadge;

  /// Subtitle on Churches tab cards for an outreach
  ///
  /// In en, this message translates to:
  /// **'Outreach of {parentTitle}'**
  String churchesTabOutreachOf(String parentTitle);

  /// Section header above full churches on the Churches tab
  ///
  /// In en, this message translates to:
  /// **'Churches'**
  String get churchesTabMainSectionTitle;

  /// Section header above outreach churches on the Churches tab
  ///
  /// In en, this message translates to:
  /// **'Outreaches'**
  String get churchesTabOutreachSectionTitle;

  /// Card title linking an outreach back to its parent church
  ///
  /// In en, this message translates to:
  /// **'Parent church'**
  String get churchHubParentChurchTitle;

  /// Card subtitle for the parent church link
  ///
  /// In en, this message translates to:
  /// **'This outreach belongs to'**
  String get churchHubParentChurchSubtitle;

  /// Card title listing baby churches under a full church
  ///
  /// In en, this message translates to:
  /// **'Outreaches'**
  String get churchHubOutreachesTitle;

  /// Card subtitle for outreaches on a church hub
  ///
  /// In en, this message translates to:
  /// **'Growing toward a full church'**
  String get churchHubOutreachesSubtitle;

  /// Empty state when a church has no outreaches
  ///
  /// In en, this message translates to:
  /// **'No outreaches yet.'**
  String get churchHubNoOutreaches;

  /// CTA to create an outreach under a church
  ///
  /// In en, this message translates to:
  /// **'Add outreach'**
  String get churchHubAddOutreach;

  /// Description under Add outreach on the church hub
  ///
  /// In en, this message translates to:
  /// **'Add a baby church with church planters.'**
  String get churchHubAddOutreachDescription;

  /// Empty Find us card when an outreach has no visit details
  ///
  /// In en, this message translates to:
  /// **'No address or maps link yet.'**
  String get churchHubOutreachFindUsEmpty;

  /// Dashboard card title for church gallery photos
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get churchHubGalleryTitle;

  /// Dashboard card subtitle for the gallery card
  ///
  /// In en, this message translates to:
  /// **'Photos from this church'**
  String get churchHubGallerySubtitle;

  /// Dashboard card subtitle for location snapshot counts
  ///
  /// In en, this message translates to:
  /// **'Activity at this location'**
  String get churchHubSnapshotSubtitle;

  /// Dashboard card subtitle for extra church pages
  ///
  /// In en, this message translates to:
  /// **'Getting here, Sunday service, and more'**
  String get churchHubPagesSubtitle;

  /// Dashboard card subtitle for recent bulletin posts
  ///
  /// In en, this message translates to:
  /// **'From the last 3 months'**
  String get churchHubRecentPostsSubtitle;

  /// Dashboard card subtitle for cell groups at this church
  ///
  /// In en, this message translates to:
  /// **'Meeting at this location'**
  String get churchHubCellGroupsSubtitle;

  /// Editor card title for church name and summary
  ///
  /// In en, this message translates to:
  /// **'Church'**
  String get churchEditorChurchCardTitle;

  /// Editor card title for outreach name and summary
  ///
  /// In en, this message translates to:
  /// **'Outreach'**
  String get churchEditorOutreachCardTitle;

  /// Label for the optional line under a church title
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get churchEditorSummaryLabel;

  /// Helper for a full church subtitle field
  ///
  /// In en, this message translates to:
  /// **'Shown under the title. Leave blank for the title only.'**
  String get churchEditorSummaryHelperChurch;

  /// Helper for an outreach subtitle field
  ///
  /// In en, this message translates to:
  /// **'Shown under the title. Leave blank to name the parent church.'**
  String get churchEditorSummaryHelperOutreach;

  /// Editor card for church vs outreach and parent
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get churchEditorStatusCardTitle;

  /// Label for Active / Hidden on the church editor
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get churchEditorVisibilityLabel;

  /// Explains Active vs Hidden vs Delete for church records
  ///
  /// In en, this message translates to:
  /// **'Active churches appear in the Churches list. Hidden churches stay saved so you can enable them again. Delete removes the record permanently.'**
  String get churchEditorVisibilityHelper;

  /// Church visibility: shown in the public Churches list
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get churchEditorVisibilityActive;

  /// Church visibility: hidden from guests until enabled again
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get churchEditorVisibilityHidden;

  /// Badge on a Churches card that is hidden from guests
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get churchesTabHiddenBadge;

  /// Banner on a hidden church hub for leaders
  ///
  /// In en, this message translates to:
  /// **'This church is hidden from the Churches list. Set Visibility to Active to show it again.'**
  String get churchInfoHiddenBanner;

  /// Label when editing a full church hub
  ///
  /// In en, this message translates to:
  /// **'Full church'**
  String get churchEditorKindChurch;

  /// Hint for full church status
  ///
  /// In en, this message translates to:
  /// **'Appears in the Churches list and uses its own location.'**
  String get churchEditorKindChurchHint;

  /// Label when editing an outreach
  ///
  /// In en, this message translates to:
  /// **'Outreach'**
  String get churchEditorKindOutreach;

  /// Hint for outreach status
  ///
  /// In en, this message translates to:
  /// **'Listed on the parent church hub until promoted.'**
  String get churchEditorKindOutreachHint;

  /// Dropdown label for outreach parent
  ///
  /// In en, this message translates to:
  /// **'Parent church'**
  String get churchEditorParentChurchLabel;

  /// Button to turn an outreach into a full church
  ///
  /// In en, this message translates to:
  /// **'Promote to full church'**
  String get churchEditorPromoteToChurch;

  /// Button to turn a full church into an outreach
  ///
  /// In en, this message translates to:
  /// **'Demote to outreach'**
  String get churchEditorDemoteToOutreach;

  /// Cancel button on church promote/demote dialogs
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get churchEditorCancel;

  /// Confirm dialog title when promoting an outreach
  ///
  /// In en, this message translates to:
  /// **'Promote to full church?'**
  String get churchEditorPromoteConfirmTitle;

  /// Confirm dialog body when promoting an outreach
  ///
  /// In en, this message translates to:
  /// **'This outreach will leave its parent and need its own location before you save.'**
  String get churchEditorPromoteConfirmBody;

  /// Alert title when promote is blocked
  ///
  /// In en, this message translates to:
  /// **'Cannot promote'**
  String get churchEditorPromoteBlockedTitle;

  /// Confirm dialog title when demoting a church
  ///
  /// In en, this message translates to:
  /// **'Demote to outreach?'**
  String get churchEditorDemoteConfirmTitle;

  /// Confirm dialog body when demoting a church
  ///
  /// In en, this message translates to:
  /// **'This church will sit under a parent and lose its location assignment. Choose the parent church.'**
  String get churchEditorDemoteConfirmBody;

  /// Alert title when demote is blocked
  ///
  /// In en, this message translates to:
  /// **'Cannot demote'**
  String get churchEditorDemoteBlockedTitle;

  /// Alert when demote has no eligible parent
  ///
  /// In en, this message translates to:
  /// **'Add another full church first to use as the parent.'**
  String get churchEditorDemoteNoParent;

  /// Alert title when church hierarchy validation fails
  ///
  /// In en, this message translates to:
  /// **'Check church details'**
  String get churchEditorValidationTitle;

  /// Alert title when two churches share a location
  ///
  /// In en, this message translates to:
  /// **'Location already used'**
  String get churchEditorLocationConflictTitle;

  /// Alert body when location is already taken
  ///
  /// In en, this message translates to:
  /// **'Location “{location}” is already used by {churchTitle}. Each church must have its own location.'**
  String churchEditorLocationConflictBody(String location, String churchTitle);

  /// Alert title when deleting a church with outreaches
  ///
  /// In en, this message translates to:
  /// **'Cannot delete'**
  String get churchEditorDeleteBlockedTitle;

  /// Alert body when deleting a church that still has outreaches
  ///
  /// In en, this message translates to:
  /// **'Promote or delete this church’s outreaches first.'**
  String get churchEditorDeleteBlockedBody;

  /// Location dropdown label on church editor
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get churchEditorLocationLabel;

  /// Helper under location dropdown
  ///
  /// In en, this message translates to:
  /// **'Each church must use a unique location from the catalogue.'**
  String get churchEditorLocationHelper;

  /// Shown instead of location dropdown on outreach editor
  ///
  /// In en, this message translates to:
  /// **'No catalogue location until this is a full church.'**
  String get churchEditorOutreachLocationHint;

  /// Address field label on church editor
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get churchEditorAddressLabel;

  /// Maps URL field label on church editor
  ///
  /// In en, this message translates to:
  /// **'Maps URL'**
  String get churchEditorMapsLabel;

  /// Tooltip for maps URL help button
  ///
  /// In en, this message translates to:
  /// **'Maps URL help'**
  String get churchEditorMapsHelpTooltip;

  /// Helper under the church location preview
  ///
  /// In en, this message translates to:
  /// **'Pin starts at the postcode. Adjust it if the building is nearby.'**
  String get churchEditorPinHint;

  /// Button that opens the church pin editor
  ///
  /// In en, this message translates to:
  /// **'Adjust pin'**
  String get churchEditorAdjustPin;

  /// Title of the church pin dialog
  ///
  /// In en, this message translates to:
  /// **'Adjust pin'**
  String get churchEditorAdjustPinTitle;

  /// Instructions in the church pin dialog
  ///
  /// In en, this message translates to:
  /// **'Move the map, then tap where the building is.'**
  String get churchEditorAdjustPinHelp;

  /// Shown when the address postcode is not in the lookup
  ///
  /// In en, this message translates to:
  /// **'That postcode could not be found. Check the address and try again.'**
  String get churchEditorPostcodeInvalid;

  /// Shown when the address postcode lookup fails
  ///
  /// In en, this message translates to:
  /// **'Could not place the pin. Check your connection and try again.'**
  String get churchEditorPostcodeLookupFailed;

  /// Caption under a single cell-group area map
  ///
  /// In en, this message translates to:
  /// **'Approximate area'**
  String get mapApproximateArea;

  /// Caption under the nearest cell-groups map
  ///
  /// In en, this message translates to:
  /// **'Approximate areas'**
  String get mapApproximateAreas;

  /// Tappable corner credit on embedded maps
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap'**
  String get mapAttribution;

  /// Shown when map tiles fail to load
  ///
  /// In en, this message translates to:
  /// **'Map could not be loaded.'**
  String get mapLoadFailed;

  /// Retry button when a map fails to load
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get mapRetry;

  /// Editor card title for location, address, and maps
  ///
  /// In en, this message translates to:
  /// **'Find us'**
  String get churchEditorVisitCardTitle;

  /// Editor card title for church social links
  ///
  /// In en, this message translates to:
  /// **'Socials'**
  String get churchEditorSocialsCardTitle;

  /// Empty hint on church socials editor card
  ///
  /// In en, this message translates to:
  /// **'No social links yet.'**
  String get churchEditorSocialsEmptyHint;

  /// Button to add a social link on the church editor
  ///
  /// In en, this message translates to:
  /// **'Add social link'**
  String get churchEditorAddSocial;

  /// Tooltip to remove a social link row
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get churchEditorRemoveSocial;

  /// Dropdown label for social platform
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get churchEditorSocialPlatformLabel;

  /// URL field label for a social link
  ///
  /// In en, this message translates to:
  /// **'Link or email'**
  String get churchEditorSocialUrlLabel;

  /// Dashboard card title for church social links
  ///
  /// In en, this message translates to:
  /// **'Socials'**
  String get churchHubSocialsTitle;

  /// Dashboard card subtitle for church social links
  ///
  /// In en, this message translates to:
  /// **'Follow and get in touch'**
  String get churchHubSocialsSubtitle;

  /// Label for Facebook social platform
  ///
  /// In en, this message translates to:
  /// **'Facebook'**
  String get churchSocialFacebook;

  /// Label for Instagram social platform
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get churchSocialInstagram;

  /// Label for YouTube social platform
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get churchSocialYoutube;

  /// Label for X / Twitter social platform
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get churchSocialX;

  /// Label for TikTok social platform
  ///
  /// In en, this message translates to:
  /// **'TikTok'**
  String get churchSocialTiktok;

  /// Label for WhatsApp social platform
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get churchSocialWhatsapp;

  /// Label for website social platform
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get churchSocialWebsite;

  /// Label for email social platform
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get churchSocialEmail;

  /// Label for a generic social / web link
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get churchSocialOther;

  /// First-paint card for pastor chips on the church editor
  ///
  /// In en, this message translates to:
  /// **'Pastors'**
  String get churchEditorPastorsCardTitle;

  /// First-paint card for planter chips on the outreach editor
  ///
  /// In en, this message translates to:
  /// **'Planters'**
  String get churchEditorPlantersCardTitle;

  /// Button to pick pastor users
  ///
  /// In en, this message translates to:
  /// **'Manage pastors'**
  String get churchEditorChoosePastors;

  /// Button to pick church planter users
  ///
  /// In en, this message translates to:
  /// **'Manage church planters'**
  String get churchEditorChoosePlanters;

  /// Label for pastors team photo URL
  ///
  /// In en, this message translates to:
  /// **'Pastors image URL'**
  String get churchEditorPastorsImageLabel;

  /// Label for planters team photo URL
  ///
  /// In en, this message translates to:
  /// **'Planters image URL'**
  String get churchEditorPlantersImageLabel;

  /// Legacy media card title; cover and gallery are separate
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get churchEditorMediaCardTitle;

  /// First-paint card for the church hub hero image URL
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get churchEditorCoverCardTitle;

  /// Collapsed gallery URL editor on the church form
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get churchEditorGalleryMoreTitle;

  /// Collapsed Quill + pastors image section on the church form
  ///
  /// In en, this message translates to:
  /// **'Pastors & History write-up'**
  String get churchEditorWriteUpMoreTitle;

  /// Collapsed Quill + planters image section on the outreach form
  ///
  /// In en, this message translates to:
  /// **'Planters & History write-up'**
  String get churchEditorWriteUpMoreTitleOutreach;

  /// Subtitle under Socials when collapsed on the church editor
  ///
  /// In en, this message translates to:
  /// **'Optional links shown on the hub'**
  String get churchEditorSocialsMoreSubtitle;

  /// Expansion for display order on the church editor
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get churchEditorMoreOptions;

  /// Label above the pastors and history Quill editor on the church form
  ///
  /// In en, this message translates to:
  /// **'About the pastors and this church'**
  String get churchEditorPastorsBodyLabel;

  /// Label above the planters and history Quill editor on the outreach form
  ///
  /// In en, this message translates to:
  /// **'About the planters and this outreach'**
  String get churchEditorPlantersBodyLabel;

  /// Primary save button on the church add/edit form
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get churchEditorSave;

  /// App bar title while resolving a post permalink
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get openPostPageTitle;

  /// Progress message while fetching a post from a link
  ///
  /// In en, this message translates to:
  /// **'Loading post…'**
  String get openPostLoading;

  /// Title when a post permalink does not match a post
  ///
  /// In en, this message translates to:
  /// **'Post not found'**
  String get openPostNotFoundTitle;

  /// Explanation when a post permalink cannot be opened
  ///
  /// In en, this message translates to:
  /// **'This post may have been removed, or the link may be incorrect.'**
  String get openPostNotFoundBody;

  /// Title when fetching a post permalink fails
  ///
  /// In en, this message translates to:
  /// **'Could not load post'**
  String get openPostLoadErrorTitle;

  /// Tooltip for the share control on an open post
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get sharePostTooltip;

  /// Title of the sheet that shares an open post
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get sharePostSheetTitle;

  /// Subtitle of the open-post share sheet
  ///
  /// In en, this message translates to:
  /// **'Send the link, the write-up, or a PDF'**
  String get sharePostSheetSubtitle;

  /// Action that shares only the post address
  ///
  /// In en, this message translates to:
  /// **'Share link'**
  String get sharePostLinkTitle;

  /// Explains that Share link sends the permalink
  ///
  /// In en, this message translates to:
  /// **'The address for this post'**
  String get sharePostLinkSubtitle;

  /// Action that shares the About text of a post
  ///
  /// In en, this message translates to:
  /// **'Share the write-up'**
  String get sharePostWriteUpTitle;

  /// Explains what the write-up share includes
  ///
  /// In en, this message translates to:
  /// **'Title, link, and the About text'**
  String get sharePostWriteUpSubtitle;

  /// Action that shares the About write-up as a PDF
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get sharePostPdfTitle;

  /// Explains what the PDF share includes
  ///
  /// In en, this message translates to:
  /// **'Title, link, and the About text with formatting'**
  String get sharePostPdfSubtitle;

  /// Progress title while a Quill PDF is being built
  ///
  /// In en, this message translates to:
  /// **'Preparing the PDF…'**
  String get sharePdfPreparing;

  /// Line placed in a PDF when a picture could not be loaded
  ///
  /// In en, this message translates to:
  /// **'Picture could not be included'**
  String get sharePdfPictureFailed;

  /// Snack when building or sharing a PDF fails
  ///
  /// In en, this message translates to:
  /// **'Could not share the PDF'**
  String get sharePdfFailed;

  /// Confirmation after the post address is copied
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get sharePostLinkCopied;

  /// Title of the dialog that copies a post write-up
  ///
  /// In en, this message translates to:
  /// **'Share post'**
  String get sharePostCopyDialogTitle;

  /// Explains the clipboard fallback when sharing a write-up
  ///
  /// In en, this message translates to:
  /// **'Your browser may not support native sharing but you can still copy the content to your clipboard:'**
  String get sharePostCopyDialogMessage;

  /// Confirmation after a post write-up is copied
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard!'**
  String get sharePostCopied;

  /// Button that copies the post write-up
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get sharePostCopyAction;

  /// Fallback text when the About body cannot be turned into plain text
  ///
  /// In en, this message translates to:
  /// **'Unable to extract post content'**
  String get sharePostExtractFailed;

  /// App bar title while resolving a person permalink
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get openPersonPageTitle;

  /// Progress message while fetching a profile from a link
  ///
  /// In en, this message translates to:
  /// **'Loading profile…'**
  String get openPersonLoading;

  /// Title when a person permalink cannot be shown
  ///
  /// In en, this message translates to:
  /// **'Profile not found'**
  String get openPersonNotFoundTitle;

  /// Explanation when a person permalink cannot be opened
  ///
  /// In en, this message translates to:
  /// **'This profile may be hidden, or the link may be incorrect.'**
  String get openPersonNotFoundBody;

  /// Title when fetching a person permalink fails
  ///
  /// In en, this message translates to:
  /// **'Could not load profile'**
  String get openPersonLoadErrorTitle;

  /// Opens the related post from a push notification dialog
  ///
  /// In en, this message translates to:
  /// **'View post'**
  String get notificationViewPost;

  /// Opens the related info page from a push notification dialog
  ///
  /// In en, this message translates to:
  /// **'View page'**
  String get notificationViewPage;

  /// Opens the related survey from a push notification dialog
  ///
  /// In en, this message translates to:
  /// **'View survey'**
  String get notificationViewSurvey;

  /// Opens today's devotionals journal from a push notification dialog
  ///
  /// In en, this message translates to:
  /// **'View journal'**
  String get notificationViewDevotional;

  /// Closes the in-app push notification dialog
  ///
  /// In en, this message translates to:
  /// **'Ok'**
  String get notificationDismiss;

  /// Empty state title on the post schedule timeline
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled yet'**
  String get scheduleEmptyTitle;

  /// Empty schedule message for authors and contributors
  ///
  /// In en, this message translates to:
  /// **'Add schedule items from the edit menu and they will appear here on the timeline.'**
  String get scheduleEmptyBodyEditor;

  /// Empty schedule message for people who cannot edit the post
  ///
  /// In en, this message translates to:
  /// **'The running order for this post has not been shared yet.'**
  String get scheduleEmptyBodyViewer;

  /// A schedule role that covers the post rather than one timed slot. Also the time line when that role has no call time.
  ///
  /// In en, this message translates to:
  /// **'Whole event'**
  String get scheduleWholeEventLabel;

  /// Explains the Whole event switch on the schedule role editor
  ///
  /// In en, this message translates to:
  /// **'Covers the whole post, not one turn in the running order.'**
  String get scheduleWholeEventHint;

  /// Optional expected start for a whole-event schedule role
  ///
  /// In en, this message translates to:
  /// **'Call time'**
  String get scheduleCallTimeLabel;

  /// Optional finish for a whole-event schedule role. Leave empty when the duty runs to the end of the post.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get scheduleCallTimeFinishLabel;

  /// Clears the start or finish on a schedule role
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get scheduleClearTime;

  /// Empty optional schedule time on a whole-event role
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get scheduleTimeOptional;

  /// Whole-event schedule role that has a start and no finish
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String scheduleStartsAt(String time);

  /// Adds the people already assigned to another schedule line that shares a ministry
  ///
  /// In en, this message translates to:
  /// **'Use {title}'**
  String scheduleUseAssignees(String title);

  /// Heading for roles that run for most of the event rather than a slot in the running order
  ///
  /// In en, this message translates to:
  /// **'All event'**
  String get scheduleAllEventSectionTitle;

  /// Shown when tapping an all-event role on the arrange schedule page
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" runs for most of the event, so it stays out of the running order'**
  String scheduleAllEventArrangeHint(String title);

  /// Heading for schedule items that have no start or end time
  ///
  /// In en, this message translates to:
  /// **'Without a time'**
  String get scheduleUntimedSectionTitle;

  /// Shown instead of a time range when a schedule item is untimed
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get scheduleNoTimeSet;

  /// Marks a schedule item that guests cannot see
  ///
  /// In en, this message translates to:
  /// **'Not shown to guests'**
  String get scheduleStaffOnly;

  /// Opens the editor for one schedule item
  ///
  /// In en, this message translates to:
  /// **'Edit Task'**
  String get scheduleEditTask;

  /// Marker for schedule items that did not fit in the visible lanes
  ///
  /// In en, this message translates to:
  /// **'+{count} parallel'**
  String scheduleParallelCount(int count);

  /// Title of the sheet listing overlapping schedule items
  ///
  /// In en, this message translates to:
  /// **'Running in parallel'**
  String get scheduleParallelSheetTitle;

  /// Subtitle of the sheet listing overlapping schedule items
  ///
  /// In en, this message translates to:
  /// **'These items overlap others already on the timeline'**
  String get scheduleParallelSheetSubtitle;

  /// Title and button label for the drag-to-rearrange schedule page
  ///
  /// In en, this message translates to:
  /// **'Arrange schedule'**
  String get scheduleArrangeTitle;

  /// Edit sheet subtitle for the arrange schedule action
  ///
  /// In en, this message translates to:
  /// **'Drag items to reorder the running time'**
  String get scheduleArrangeSubtitle;

  /// Title of the first page of the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get postEditMenuTitle;

  /// Subtitle of the first page of the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Update the write-up, photos, and who was there'**
  String get postEditMenuSubtitle;

  /// Section label for About, title, and media on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get postEditContentSection;

  /// Section label for attendance and interest on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get postEditPeopleSection;

  /// Opens the post body editor from the edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit About'**
  String get postEditAboutTitle;

  /// Subtitle for Edit About on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Update the post write-up'**
  String get postEditAboutSubtitle;

  /// Opens title, date, and location editing from the edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit title & details'**
  String get postEditTitleDetailsTitle;

  /// Subtitle for title and details on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Title, date, and location'**
  String get postEditTitleDetailsSubtitle;

  /// Opens the media gallery editor from the edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit Media'**
  String get postEditMediaTitle;

  /// Subtitle for Edit Media on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Photos, videos, and the cover'**
  String get postEditMediaSubtitle;

  /// Opens the post People tab for interest and attendance
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get postEditPeopleTitle;

  /// Subtitle for People on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Interest and attendance'**
  String get postEditPeopleSubtitle;

  /// Edit-post sheet row and page title for schedule actions
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get postEditScheduleTitle;

  /// What the schedule group on the edit-post sheet contains
  ///
  /// In en, this message translates to:
  /// **'Add a slot, reorder, or apply a preset'**
  String get postEditScheduleSubtitle;

  /// Nested page for speakers and contributors on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get postEditTeamTitle;

  /// Subtitle for the Team page on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Speakers and who can edit'**
  String get postEditTeamSubtitle;

  /// Nested page for advanced and leader tools on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get postEditMoreTitle;

  /// More-page subtitle for editors who are not leaders
  ///
  /// In en, this message translates to:
  /// **'Expected attendance and other tools'**
  String get postEditMoreSubtitle;

  /// More-page subtitle when the viewer is a leader
  ///
  /// In en, this message translates to:
  /// **'Attendance, related posts, and notify'**
  String get postEditMoreSubtitleLeader;

  /// Adds a programme role or time slot from the schedule page
  ///
  /// In en, this message translates to:
  /// **'Add Schedule'**
  String get postEditAddScheduleTitle;

  /// Subtitle for Add Schedule on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Add a program role or time slot'**
  String get postEditAddScheduleSubtitle;

  /// Replaces the running order from a template preset
  ///
  /// In en, this message translates to:
  /// **'Apply schedule preset'**
  String get postEditApplySchedulePresetTitle;

  /// Subtitle for Apply schedule preset on the post edit sheet
  ///
  /// In en, this message translates to:
  /// **'Replace the running order from a template'**
  String get postEditApplySchedulePresetSubtitle;

  /// Manages up to three speakers on the Team page
  ///
  /// In en, this message translates to:
  /// **'Speakers'**
  String get postEditSpeakersTitle;

  /// Subtitle for Speakers on the Team page
  ///
  /// In en, this message translates to:
  /// **'Up to 3. The first is the cover photo'**
  String get postEditSpeakersSubtitle;

  /// Opens who can edit this post from the Team page
  ///
  /// In en, this message translates to:
  /// **'Manage contributors'**
  String get postEditContributorsTitle;

  /// Subtitle for Manage contributors on the Team page
  ///
  /// In en, this message translates to:
  /// **'Who can edit this post'**
  String get postEditContributorsSubtitle;

  /// Applies an expected-attendance preset from More
  ///
  /// In en, this message translates to:
  /// **'Apply expected attendance'**
  String get postEditApplyExpectedAttendanceTitle;

  /// Subtitle for Apply expected attendance on More
  ///
  /// In en, this message translates to:
  /// **'Replace expected people from a template'**
  String get postEditApplyExpectedAttendanceSubtitle;

  /// Section label for broadcast and scheduled-member notify on More
  ///
  /// In en, this message translates to:
  /// **'Notify'**
  String get postEditNotifySection;

  /// Sends a broadcast to this post's notification topics
  ///
  /// In en, this message translates to:
  /// **'Broadcast'**
  String get postEditBroadcastTitle;

  /// Short subtitle for Broadcast on More
  ///
  /// In en, this message translates to:
  /// **'Notify this post\'s topics'**
  String get postEditBroadcastSubtitle;

  /// Notifies people assigned on the schedule
  ///
  /// In en, this message translates to:
  /// **'Scheduled members'**
  String get postEditScheduledMembersTitle;

  /// Subtitle for Scheduled members on More
  ///
  /// In en, this message translates to:
  /// **'Notify people assigned on the schedule'**
  String get postEditScheduledMembersSubtitle;

  /// Leader row on the edit-post sheet that opens related-post actions
  ///
  /// In en, this message translates to:
  /// **'Create related posts'**
  String get postEditRelatedTitle;

  /// Title of the related-posts page inside the edit-post sheet
  ///
  /// In en, this message translates to:
  /// **'Related posts'**
  String get postEditRelatedPageTitle;

  /// Related-posts group subtitle when this post has no parent
  ///
  /// In en, this message translates to:
  /// **'A child post, or several at once'**
  String get postEditRelatedSubtitle;

  /// Related-posts group subtitle when this post already has a parent
  ///
  /// In en, this message translates to:
  /// **'A sibling, a child, or several at once'**
  String get postEditRelatedWithSiblingSubtitle;

  /// Creates a sibling under the same parent from Related
  ///
  /// In en, this message translates to:
  /// **'Create Sibling Post'**
  String get postEditCreateSiblingTitle;

  /// Subtitle for Create Sibling Post
  ///
  /// In en, this message translates to:
  /// **'New post under the same parent'**
  String get postEditCreateSiblingSubtitle;

  /// Creates a child post under this one from Related
  ///
  /// In en, this message translates to:
  /// **'Create Child Post'**
  String get postEditCreateChildTitle;

  /// Subtitle for Create Child Post
  ///
  /// In en, this message translates to:
  /// **'New related post under this one'**
  String get postEditCreateChildSubtitle;

  /// Creates several related posts at once from Related
  ///
  /// In en, this message translates to:
  /// **'Bulk Create Related Posts'**
  String get postEditBulkCreateTitle;

  /// Subtitle for Bulk Create Related Posts
  ///
  /// In en, this message translates to:
  /// **'Create several related posts at once'**
  String get postEditBulkCreateSubtitle;

  /// Empty state when the open post has no parent or children
  ///
  /// In en, this message translates to:
  /// **'No related posts'**
  String get relatedPostsEmpty;

  /// Empty state when the related-posts relation or time filter matches nothing
  ///
  /// In en, this message translates to:
  /// **'No posts in this category'**
  String get relatedPostsEmptyCategory;

  /// Initial status while related posts load
  ///
  /// In en, this message translates to:
  /// **'Loading related posts…'**
  String get relatedPostsLoading;

  /// Step status while fetching related post heads
  ///
  /// In en, this message translates to:
  /// **'Fetching related posts…'**
  String get relatedPostsFetching;

  /// Final step status after related posts load
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get relatedPostsDone;

  /// Error title when related posts fail to load
  ///
  /// In en, this message translates to:
  /// **'Could not load related posts'**
  String get relatedPostsLoadError;

  /// Related posts chip: show parent, siblings, and children
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get relatedPostsFilterAll;

  /// Related posts chip: show only the parent post
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get relatedPostsFilterParent;

  /// Related posts chip: show sibling posts under the same parent
  ///
  /// In en, this message translates to:
  /// **'Siblings'**
  String get relatedPostsFilterSiblings;

  /// Related posts chip: show child posts of this post
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get relatedPostsFilterChildren;

  /// Secondary sheet title for folder and single-link media add
  ///
  /// In en, this message translates to:
  /// **'More ways to add'**
  String get editGalleryMoreWaysToAddTitle;

  /// Subtitle for the More ways to add media sheet
  ///
  /// In en, this message translates to:
  /// **'Folder link, or one image or video'**
  String get editGalleryMoreWaysToAddSubtitle;

  /// Primary button to pick photos from the shared month folder when personal Drive upload is unavailable
  ///
  /// In en, this message translates to:
  /// **'Choose from this month'**
  String get editGalleryChooseFromThisMonth;

  /// Primary button to pick photos from the signed-in person's Drive folder, including earlier months and other posts
  ///
  /// In en, this message translates to:
  /// **'Your photos'**
  String get editGalleryYourPhotos;

  /// Empty gallery when the personal Drive folder is the default add path
  ///
  /// In en, this message translates to:
  /// **'Upload photos or choose from your folder. A shared folder or a pasted link is under More ways to add.'**
  String get editGalleryEmptyBodyPersonal;

  /// Secondary add path: the Services or Cell Groups month pool
  ///
  /// In en, this message translates to:
  /// **'Shared month folder'**
  String get editGallerySharedMonthFolder;

  /// Subtitle for the shared month folder option
  ///
  /// In en, this message translates to:
  /// **'Services or cell groups, this month or last'**
  String get editGallerySharedMonthFolderSubtitle;

  /// More ways sheet subtitle when Your photos is the primary add path
  ///
  /// In en, this message translates to:
  /// **'Shared folder, a folder link, or one image or video'**
  String get editGalleryMoreWaysToAddSubtitlePersonal;

  /// Cell-group leader button to multi-pick device photos into their Drive month folder
  ///
  /// In en, this message translates to:
  /// **'Upload photos'**
  String get editGalleryUploadPhotos;

  /// Opens secondary add methods on the edit gallery page
  ///
  /// In en, this message translates to:
  /// **'More ways to add'**
  String get editGalleryMoreWaysToAddButton;

  /// Adds media from a pasted Drive event folder link
  ///
  /// In en, this message translates to:
  /// **'Bulk add from a folder'**
  String get editGalleryBulkAddFromFolder;

  /// Subtitle for bulk add from a folder
  ///
  /// In en, this message translates to:
  /// **'Paste an event folder link'**
  String get editGalleryBulkAddFromFolderSubtitle;

  /// Adds one image from a URL
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get editGalleryAddImage;

  /// Subtitle for Add image
  ///
  /// In en, this message translates to:
  /// **'Paste a single image link'**
  String get editGalleryAddImageSubtitle;

  /// Adds one video from a URL
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get editGalleryAddVideo;

  /// Subtitle for Add video
  ///
  /// In en, this message translates to:
  /// **'Paste a single video link'**
  String get editGalleryAddVideoSubtitle;

  /// Section title for key media shown on the bulletin card
  ///
  /// In en, this message translates to:
  /// **'On the post card'**
  String get editGalleryKeyMediaTitle;

  /// Key media count and cover hint (legacy; prefer shown-on-card line)
  ///
  /// In en, this message translates to:
  /// **'{count}/{max} items · first image is the cover'**
  String editGalleryKeyMediaSubtitle(int count, int max);

  /// One-line helper under the cover strip on Edit Gallery
  ///
  /// In en, this message translates to:
  /// **'Shown on the bulletin card'**
  String get editGalleryShownOnBulletinCard;

  /// Opens template cover picker from the Edit Gallery cover strip
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get editGalleryChangeCover;

  /// Empty cover strip when no key media is set
  ///
  /// In en, this message translates to:
  /// **'Nothing on the card yet'**
  String get editGalleryNothingOnCard;

  /// Hint under empty cover strip
  ///
  /// In en, this message translates to:
  /// **'Add photos below, then mark one for the card'**
  String get editGalleryNothingOnCardHint;

  /// Badge on the cover image in Edit Gallery
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get editGalleryCoverBadge;

  /// Badge when a gallery item is also shown on the post card
  ///
  /// In en, this message translates to:
  /// **'On the card'**
  String get editGalleryOnTheCardBadge;

  /// Overflow action to use this image as the post cover
  ///
  /// In en, this message translates to:
  /// **'Make cover'**
  String get editGalleryMakeCover;

  /// Overflow action to show this item on the post card
  ///
  /// In en, this message translates to:
  /// **'Add to card'**
  String get editGalleryAddToCard;

  /// Overflow action to stop showing this item on the post card
  ///
  /// In en, this message translates to:
  /// **'Remove from card'**
  String get editGalleryRemoveFromCard;

  /// Overflow action to move a gallery item earlier
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get editGalleryMoveEarlier;

  /// Overflow action to move a gallery item later
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get editGalleryMoveLater;

  /// Overflow action to edit a media caption
  ///
  /// In en, this message translates to:
  /// **'Edit caption'**
  String get editGalleryEditCaption;

  /// Overflow action for video thumbnail URL
  ///
  /// In en, this message translates to:
  /// **'Edit video thumbnail'**
  String get editGalleryEditVideoThumbnail;

  /// Overflow action to delete a gallery item
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get editGalleryDeleteMedia;

  /// Sheet title for quiet gallery tile overflow
  ///
  /// In en, this message translates to:
  /// **'Photo options'**
  String get editGalleryItemActionsTitle;

  /// Sheet subtitle for quiet gallery tile overflow
  ///
  /// In en, this message translates to:
  /// **'Cover, card, order, caption, or delete'**
  String get editGalleryItemActionsSubtitle;

  /// Shown when Make cover / Add to card cannot fit another item
  ///
  /// In en, this message translates to:
  /// **'The card is full ({max}). Remove one first.'**
  String editGalleryCardFullSnack(int max);

  /// Section title for the single gallery list on Edit Gallery
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get editGalleryPostMediaTitle;

  /// Gallery item count hint
  ///
  /// In en, this message translates to:
  /// **'{count} · shown on the Media tab'**
  String editGalleryPostMediaSubtitle(int count);

  /// Empty state title when the gallery has no media
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get editGalleryEmptyTitle;

  /// Empty state body pointing at the media happy path
  ///
  /// In en, this message translates to:
  /// **'Choose photos from this month’s shared folder. Other add options are under More ways to add.'**
  String get editGalleryEmptyBody;

  /// Secondary control to reveal or focus the media URL field
  ///
  /// In en, this message translates to:
  /// **'Paste a link'**
  String get addMediaPasteALink;

  /// Primary add-image action for cell-group leaders on web
  ///
  /// In en, this message translates to:
  /// **'Upload photo'**
  String get addMediaUploadPhoto;

  /// Secondary add-image action to pick from the leader month folder
  ///
  /// In en, this message translates to:
  /// **'Choose existing'**
  String get addMediaChooseExisting;

  /// Title of the Quill image insert chooser and paste dialog
  ///
  /// In en, this message translates to:
  /// **'Insert image'**
  String get quillInsertImageTitle;

  /// Toolbar tooltip when Quill can upload or choose a personal-folder photo
  ///
  /// In en, this message translates to:
  /// **'Insert image'**
  String get quillInsertImageTooltip;

  /// Subtitle on the Quill insert-image chooser
  ///
  /// In en, this message translates to:
  /// **'Upload a photo, choose one from your folder, or paste a link'**
  String get quillInsertImageChooserSubtitle;

  /// Chooser row for uploading a photo into the personal Drive folder
  ///
  /// In en, this message translates to:
  /// **'Add a new photo to this month’s folder'**
  String get quillInsertImageUploadSubtitle;

  /// Chooser row for picking a photo already in the personal Drive folder
  ///
  /// In en, this message translates to:
  /// **'Photos already in your folder'**
  String get quillInsertImageChooseSubtitle;

  /// Chooser row that opens the paste-URL insert dialog
  ///
  /// In en, this message translates to:
  /// **'A public HTTPS link, including a Drive share'**
  String get quillInsertImagePasteSubtitle;

  /// Title when the personal Drive folder has no photos to insert
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get quillNoPhotosYetTitle;

  /// Asks whether to upload after Choose existing finds an empty folder
  ///
  /// In en, this message translates to:
  /// **'Your folder does not have any photos yet. Upload one now?'**
  String get quillNoPhotosYetOfferUpload;

  /// Error title when the device photo picker fails
  ///
  /// In en, this message translates to:
  /// **'Could not open that photo'**
  String get personalDriveCouldNotOpenPhoto;

  /// Error title when a picked photo is over the Drive upload cap
  ///
  /// In en, this message translates to:
  /// **'Photo is too large'**
  String get personalDrivePhotoTooLargeTitle;

  /// Error body when a picked photo is over the Drive upload cap
  ///
  /// In en, this message translates to:
  /// **'This photo is over 15 MB. Choose a smaller one.'**
  String get personalDrivePhotoTooLargeBody;

  /// Error title when creating or opening the personal Drive folder fails
  ///
  /// In en, this message translates to:
  /// **'Could not open your photo folder'**
  String get personalDriveCouldNotOpenFolder;

  /// Progress message while a Drive photo is compressed
  ///
  /// In en, this message translates to:
  /// **'Compressing…'**
  String get personalDriveCompressing;

  /// Progress message while a Drive photo is uploaded
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get personalDriveUploading;

  /// Error title when a Drive photo upload fails
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get personalDriveUploadFailed;

  /// Progress message after a Drive photo upload finishes
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get personalDriveUploadDone;

  /// Progress subtitle while personal Drive photos are listed
  ///
  /// In en, this message translates to:
  /// **'Loading photos…'**
  String get personalDriveLoadingPhotos;

  /// Error title when listing personal Drive photos fails
  ///
  /// In en, this message translates to:
  /// **'Could not load photos'**
  String get personalDriveCouldNotLoadPhotos;

  /// Label for the paste-URL field on Add image / Add video
  ///
  /// In en, this message translates to:
  /// **'Media URL'**
  String get addMediaUrlLabel;

  /// Hint for the media URL field
  ///
  /// In en, this message translates to:
  /// **'Tap to paste URL from clipboard'**
  String get addMediaUrlHint;

  /// Link under the paste-URL path on Add media
  ///
  /// In en, this message translates to:
  /// **'Open Google Drive'**
  String get addMediaOpenGoogleDrive;

  /// Short steps banner for leader upload path on Add image
  ///
  /// In en, this message translates to:
  /// **'1. Upload a photo or choose existing  ·  2. The link is checked  ·  3. Add'**
  String get addMediaLeaderSteps;

  /// Short steps banner for paste-URL path on Add image / video
  ///
  /// In en, this message translates to:
  /// **'1. Paste a public URL  ·  2. The link is checked  ·  3. Add'**
  String get addMediaPasteSteps;

  /// Keeps the new arrangement and closes the arrange schedule page
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get scheduleArrangeDone;

  /// Shown when the arrange schedule page has nothing to lay out
  ///
  /// In en, this message translates to:
  /// **'Add timed schedule items before arranging them.'**
  String get scheduleArrangeEmpty;

  /// Drag mode where later schedule items move out of the way
  ///
  /// In en, this message translates to:
  /// **'Cascade'**
  String get scheduleArrangeModeCascade;

  /// Drag mode where other schedule items keep their times
  ///
  /// In en, this message translates to:
  /// **'Parallel'**
  String get scheduleArrangeModeParallel;

  /// Helper text for cascade drag mode
  ///
  /// In en, this message translates to:
  /// **'Long press an item and drag it. Anything it lands on moves later to keep the running order.'**
  String get scheduleArrangeCascadeHint;

  /// Helper text for parallel drag mode
  ///
  /// In en, this message translates to:
  /// **'Long press an item and drag it. Everything else keeps its time, so items can run at the same time.'**
  String get scheduleArrangeParallelHint;

  /// Setting that lets people who are not signed in see this person's full surname
  ///
  /// In en, this message translates to:
  /// **'Full Surname for Guests'**
  String get showFullSurnameToGuestsTitle;

  /// Explains the guest surname setting. Off shows a first name and initial.
  ///
  /// In en, this message translates to:
  /// **'People who are not signed in see your first name and surname initial, unless this is on.'**
  String get showFullSurnameToGuestsSubtitle;

  /// Guest surname setting is enabled
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get showFullSurnameToGuestsOn;

  /// Guest surname setting is disabled
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get showFullSurnameToGuestsOff;

  /// Shown when saving the guest surname setting fails
  ///
  /// In en, this message translates to:
  /// **'Could not update that setting. Try again.'**
  String get showFullSurnameToGuestsSaveFailed;

  /// Snackbar telling the user how to move a schedule item
  ///
  /// In en, this message translates to:
  /// **'Long press \"{title}\" to drag it'**
  String scheduleArrangeDragHint(String title);

  /// Personal admin menu item for repeating post reminders
  ///
  /// In en, this message translates to:
  /// **'Scheduled Notifications'**
  String get notificationSchedulesMenuTitle;

  /// Personal admin menu subtitle for scheduled notifications
  ///
  /// In en, this message translates to:
  /// **'Reminders from tagged posts'**
  String get notificationSchedulesMenuSubtitle;

  /// Title of the scheduled notifications hub
  ///
  /// In en, this message translates to:
  /// **'Scheduled Notifications'**
  String get notificationSchedulesTitle;

  /// Empty state title on the scheduled notifications hub
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get notificationSchedulesEmptyTitle;

  /// Empty state body on the scheduled notifications hub
  ///
  /// In en, this message translates to:
  /// **'Add a reminder for a post tag at one location. The next matching post is sent on its own.'**
  String get notificationSchedulesEmptyBody;

  /// Button to create a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get notificationSchedulesAdd;

  /// Title of the sheet for a new scheduled notification
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get notificationSchedulesAddTitle;

  /// Title of the sheet for an existing scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get notificationSchedulesEditTitle;

  /// Subtitle of the scheduled notification editor
  ///
  /// In en, this message translates to:
  /// **'One post tag at one location. The next matching post is sent to that site, showing the post title and subtitle.'**
  String get notificationSchedulesEditSubtitle;

  /// Saves a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notificationSchedulesSave;

  /// Progress title while a scheduled notification is saved
  ///
  /// In en, this message translates to:
  /// **'Saving reminder'**
  String get notificationSchedulesSaving;

  /// Deletes a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notificationSchedulesDelete;

  /// Confirmation title before deleting a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Delete this reminder?'**
  String get notificationSchedulesDeleteTitle;

  /// Confirmation body before deleting a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'It will stop sending. Posts that already went out are unchanged.'**
  String get notificationSchedulesDeleteBody;

  /// Progress title while a scheduled notification is deleted
  ///
  /// In en, this message translates to:
  /// **'Deleting reminder'**
  String get notificationSchedulesDeleting;

  /// Label for the post tag on a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Post tag'**
  String get notificationSchedulesTagLabel;

  /// Label for the location on a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get notificationSchedulesLocationLabel;

  /// Label for the timing choice on a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'When to send'**
  String get notificationSchedulesTimingLabel;

  /// Timing choice: the day before the event
  ///
  /// In en, this message translates to:
  /// **'Day before'**
  String get notificationSchedulesTimingDayBefore;

  /// Timing choice: the morning of the event
  ///
  /// In en, this message translates to:
  /// **'Morning of'**
  String get notificationSchedulesTimingMorningOf;

  /// Timing choice: a number of hours before the start
  ///
  /// In en, this message translates to:
  /// **'Hours before'**
  String get notificationSchedulesTimingHoursBefore;

  /// Card summary for a day-before reminder
  ///
  /// In en, this message translates to:
  /// **'Day before at {time}'**
  String notificationSchedulesTimingDayBeforeAt(String time);

  /// Card summary for a morning-of reminder
  ///
  /// In en, this message translates to:
  /// **'Morning of the event at {time}'**
  String notificationSchedulesTimingMorningAt(String time);

  /// Card summary for an hours-before reminder
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour before the start} other{{hours} hours before the start}}'**
  String notificationSchedulesTimingHours(int hours);

  /// Label for the Europe/London clock time on a reminder
  ///
  /// In en, this message translates to:
  /// **'Time (UK)'**
  String get notificationSchedulesClockLabel;

  /// Label for how many hours before the event to send
  ///
  /// In en, this message translates to:
  /// **'Hours before the start'**
  String get notificationSchedulesHoursLabel;

  /// Validation message for the hours-before field
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 48.'**
  String get notificationSchedulesHoursInvalid;

  /// Who receives a scheduled notification
  ///
  /// In en, this message translates to:
  /// **'Sends to {audience}'**
  String notificationSchedulesAudience(String audience);

  /// The next post a reminder will announce
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String notificationSchedulesNext(String title);

  /// When the next reminder will be sent
  ///
  /// In en, this message translates to:
  /// **'Sends {when}'**
  String notificationSchedulesSendsAt(String when);

  /// Shown when a morning-of clock is after the event start
  ///
  /// In en, this message translates to:
  /// **'This post starts before the chosen time, so it will not be sent.'**
  String get notificationSchedulesMorningAfterStart;

  /// Shown when a reminder has no matching post in the next two weeks
  ///
  /// In en, this message translates to:
  /// **'No upcoming post with this tag at this location.'**
  String get notificationSchedulesNoUpcoming;

  /// When this reminder last sent
  ///
  /// In en, this message translates to:
  /// **'Last sent {when}'**
  String notificationSchedulesLastSent(String when);

  /// Error from the last attempt to send this reminder
  ///
  /// In en, this message translates to:
  /// **'Last send failed: {error}'**
  String notificationSchedulesLastError(String error);

  /// Shown when a reminder's post tag no longer exists
  ///
  /// In en, this message translates to:
  /// **'Unknown tag'**
  String get notificationSchedulesUnknownTag;

  /// Shown if someone who is not an area admin opens the hub
  ///
  /// In en, this message translates to:
  /// **'Only area admins can manage scheduled notifications.'**
  String get notificationSchedulesNotAllowed;

  /// Shown when saving a scheduled notification fails
  ///
  /// In en, this message translates to:
  /// **'Could not save that reminder. Try again.'**
  String get notificationSchedulesSaveFailed;

  /// Title when the scheduled notifications hub fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load scheduled notifications'**
  String get notificationSchedulesLoadFailed;

  /// Shown when there are no post tags to attach a reminder to
  ///
  /// In en, this message translates to:
  /// **'Add a post tag before creating a reminder.'**
  String get notificationSchedulesNeedTag;

  /// Shown when there are no locations to attach a reminder to
  ///
  /// In en, this message translates to:
  /// **'Add a location before creating a reminder.'**
  String get notificationSchedulesNeedLocation;

  /// Sends a sample of this reminder to the current device only
  ///
  /// In en, this message translates to:
  /// **'Send test to me'**
  String get notificationSchedulesTest;

  /// Label while a scheduled-notification test is in flight
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get notificationSchedulesTestSending;

  /// Confirm before sending a scheduled-notification sample
  ///
  /// In en, this message translates to:
  /// **'Send a test to this device?'**
  String get notificationSchedulesTestTitle;

  /// Explains that a scheduled-notification test stays on this device
  ///
  /// In en, this message translates to:
  /// **'This sends “{title}” only to this device. Nobody else is notified, and the reminder still counts as unsent.'**
  String notificationSchedulesTestBody(String title);

  /// Success after a scheduled-notification test
  ///
  /// In en, this message translates to:
  /// **'Test sent — check for a notification on this device.'**
  String get notificationSchedulesTestSent;

  /// Shown when a scheduled-notification test has no device token
  ///
  /// In en, this message translates to:
  /// **'No push token on this device. Turn notifications on under Personal → Settings → Push Notifications.'**
  String get notificationSchedulesTestNoToken;

  /// Shown when a scheduled-notification test fails
  ///
  /// In en, this message translates to:
  /// **'Could not send that test. Try again.'**
  String get notificationSchedulesTestFailed;

  /// Progress message while scheduled notifications load
  ///
  /// In en, this message translates to:
  /// **'Loading reminders'**
  String get notificationSchedulesLoading;

  /// Queues a timed reminder send to this area admin on the next automatic tick
  ///
  /// In en, this message translates to:
  /// **'Send a live check to me'**
  String get notificationSchedulesLiveCheck;

  /// Heading for the timed self-check card on Scheduled Notifications
  ///
  /// In en, this message translates to:
  /// **'Live check'**
  String get notificationSchedulesLiveCheckTitle;

  /// Shows when the next 15-minute reminder job will run
  ///
  /// In en, this message translates to:
  /// **'The next automatic send is {when}.'**
  String notificationSchedulesLiveCheckNextTick(String when);

  /// Explains the timed self-check before the area admin queues it
  ///
  /// In en, this message translates to:
  /// **'This waits for that automatic send, then delivers “{title}” only to this account. Nobody else is notified, and the reminder still counts as unsent.'**
  String notificationSchedulesLiveCheckBody(String title);

  /// Shown when no reminder has a next matching post to copy
  ///
  /// In en, this message translates to:
  /// **'Add a reminder with an upcoming post before sending a live check.'**
  String get notificationSchedulesLiveCheckNeedPost;

  /// Shown while a live check is waiting for the next scheduler tick
  ///
  /// In en, this message translates to:
  /// **'Waiting for the automatic send at {when}. Stay on this page or come back after that time.'**
  String notificationSchedulesLiveCheckPending(String when);

  /// Shown after the scheduled job delivered the live check
  ///
  /// In en, this message translates to:
  /// **'Live check sent {when}. Look for the notification on this device.'**
  String notificationSchedulesLiveCheckSent(String when);

  /// Shown when the scheduled job could not deliver the live check
  ///
  /// In en, this message translates to:
  /// **'Live check failed: {error}'**
  String notificationSchedulesLiveCheckFailed(String error);

  /// Shown when saving a pending live check fails
  ///
  /// In en, this message translates to:
  /// **'Could not queue that live check. Try again.'**
  String get notificationSchedulesLiveCheckQueueFailed;

  /// Deletes a pending live check before the automatic send
  ///
  /// In en, this message translates to:
  /// **'Cancel live check'**
  String get notificationSchedulesLiveCheckCancel;

  /// Names which reminder the live check will copy
  ///
  /// In en, this message translates to:
  /// **'Uses the next post for {tag} in {location}.'**
  String notificationSchedulesLiveCheckUses(String tag, String location);

  /// Closes the full-screen photo and video viewer
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get galleryClose;

  /// Which item is open in the photo and video viewer
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String galleryPosition(int current, int total);

  /// Shown when a photo in the viewer fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not load this photo'**
  String get galleryImageFailed;

  /// Shown when a video in the viewer fails to start
  ///
  /// In en, this message translates to:
  /// **'Could not play this video'**
  String get galleryVideoFailed;

  /// Retries a photo or video that failed to load in the viewer
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get galleryRetry;

  /// Starts video playback in the viewer
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get galleryPlay;

  /// Pauses video playback in the viewer
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get galleryPause;

  /// Repeats the current video when it reaches the end
  ///
  /// In en, this message translates to:
  /// **'Loop'**
  String get galleryLoop;

  /// Shown when a gallery item is neither a photo nor a video
  ///
  /// In en, this message translates to:
  /// **'This file cannot be shown'**
  String get galleryMediaUnsupported;

  /// Button on an existing post that appends shortened attendee names to the title
  ///
  /// In en, this message translates to:
  /// **'Add who attended'**
  String get postTitleAddAttendees;

  /// Hint under Add who attended on the post title editor
  ///
  /// In en, this message translates to:
  /// **'Shuffles shortened names into the title. People who do not fit are shown as +N.'**
  String get postTitleAddAttendeesHint;

  /// Shown when the attended list has no usable names for the title
  ///
  /// In en, this message translates to:
  /// **'No names to add'**
  String get postTitleAddAttendeesNoNames;

  /// Shown when Add who attended is used before the title is filled in
  ///
  /// In en, this message translates to:
  /// **'Enter a title first'**
  String get postTitleAddAttendeesNeedTitle;

  /// Shown when the post title has no room for a shortened attendee name
  ///
  /// In en, this message translates to:
  /// **'Title is already too long to add names'**
  String get postTitleAddAttendeesTooLong;

  /// Header of the card on the new post Header tab that holds the period parent switch
  ///
  /// In en, this message translates to:
  /// **'Related posts'**
  String get postPeriodParentSection;

  /// Explanation above the period parent switch when creating a post
  ///
  /// In en, this message translates to:
  /// **'A period parent groups meeting posts for a term or season.'**
  String get postPeriodParentIntro;

  /// Switch label that marks a post as a period parent
  ///
  /// In en, this message translates to:
  /// **'Period parent'**
  String get postPeriodParentTitle;

  /// Subtitle under the period parent switch
  ///
  /// In en, this message translates to:
  /// **'Allow other posts to attach under this one'**
  String get postPeriodParentSubtitle;

  /// App bar control that opens the main section when a shared link is the first page
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get permalinkGoHome;

  /// Title of the donations page and the menu item that opens it
  ///
  /// In en, this message translates to:
  /// **'Donations'**
  String get donationsTitle;

  /// Subtitle on the Personal and About shortcuts to the donations page
  ///
  /// In en, this message translates to:
  /// **'Give by bank transfer'**
  String get donationsMenuSubtitle;

  /// Button on the About tab that opens the donations page
  ///
  /// In en, this message translates to:
  /// **'How to give'**
  String get donationsOpen;

  /// Heading on the donations page intro
  ///
  /// In en, this message translates to:
  /// **'Support CTRIM'**
  String get donationsIntroTitle;

  /// Intro paragraph on the donations page
  ///
  /// In en, this message translates to:
  /// **'Gifts are made by bank transfer. Use the account details below.'**
  String get donationsIntroBody;

  /// Title of the verse card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Scripture'**
  String get donationsVerseTitle;

  /// Bible reference for the verse card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Malachi 3:10 (NIV)'**
  String get donationsVerseReference;

  /// Verse body for the donations page scripture card
  ///
  /// In en, this message translates to:
  /// **'“Bring the whole tithe into the storehouse, that there may be food in my house. Test me in this,” says the Lord Almighty, “and see if I will not throw open the floodgates of heaven and pour out so much blessing that there will not be room enough to store it.”'**
  String get donationsVerseBody;

  /// Heading of the bank-details card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get donationsBankTitle;

  /// Subtitle of the bank-details card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Send a gift from your bank'**
  String get donationsBankSubtitle;

  /// Shown on the donations page when no account details have been added yet
  ///
  /// In en, this message translates to:
  /// **'Bank transfer details will be listed here.'**
  String get donationsBankPending;

  /// Label for the donation account name
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get donationsAccountName;

  /// Label for the donation sort code
  ///
  /// In en, this message translates to:
  /// **'Sort code'**
  String get donationsSortCode;

  /// Label for the donation account number
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get donationsAccountNumber;

  /// Label for the reference a donor should use
  ///
  /// In en, this message translates to:
  /// **'Payment reference'**
  String get donationsReference;

  /// Tooltip on a button that copies one bank detail
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get donationsCopy;

  /// Button that copies every bank detail
  ///
  /// In en, this message translates to:
  /// **'Copy bank details'**
  String get donationsCopyAll;

  /// Confirmation after a bank detail is copied
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get donationsCopied;

  /// Heading of the notes card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get donationsNotesTitle;

  /// Subtitle of the notes card on the donations page
  ///
  /// In en, this message translates to:
  /// **'Before you send a gift'**
  String get donationsNotesSubtitle;

  /// Chip beside a person on their first attendance in this cell group or post tag
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get attendanceVisitNew;

  /// Chip beside a person on their second or third attendance in this cell group or post tag
  ///
  /// In en, this message translates to:
  /// **'Back again'**
  String get attendanceVisitReturning;

  /// Retry button on a full-page load error
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get loadProgressRetry;

  /// Explains IndexedDB / in-app browser load failures and asks the user to open the page outside that app
  ///
  /// In en, this message translates to:
  /// **'This page could not load in a browser built into another app (for example Messenger). Open it in Chrome, Safari, or another dedicated browser.'**
  String get loadErrorOpenInBrowserBody;

  /// Primary button that opens the current page URL in a dedicated browser
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get loadErrorOpenInBrowserButton;

  /// Expands the raw error text on a load failure so the user can share it with support
  ///
  /// In en, this message translates to:
  /// **'See technical details'**
  String get loadErrorSeeDetails;

  /// Collapses the raw error text on a load failure
  ///
  /// In en, this message translates to:
  /// **'Hide technical details'**
  String get loadErrorHideDetails;

  /// Copies the page URL, raw error, and stack trace when available
  ///
  /// In en, this message translates to:
  /// **'Copy error details'**
  String get loadErrorCopyDetails;

  /// Snack bar after copying load-error details
  ///
  /// In en, this message translates to:
  /// **'Error details copied'**
  String get loadErrorDetailsCopied;

  /// App bar title for the Personal push-notifications settings page
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get personalNotificationsPageTitle;

  /// Title when a guest opens a member-only Personal permalink
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get signedInPermalinkRequiredTitle;

  /// Explains that a Personal deep link needs a signed-in account
  ///
  /// In en, this message translates to:
  /// **'This page is for signed-in members. Sign in or create an account, then open the link again.'**
  String get signedInPermalinkRequiredBody;

  /// Button on a member-only permalink that opens registration / sign-in
  ///
  /// In en, this message translates to:
  /// **'Sign in or create account'**
  String get signedInPermalinkSignIn;

  /// Personal admin menu item for seasonal service programmes
  ///
  /// In en, this message translates to:
  /// **'Season programmes'**
  String get seasonProgrammesMenuTitle;

  /// Personal admin menu subtitle for season programmes
  ///
  /// In en, this message translates to:
  /// **'Quarterly services and the weekly fill'**
  String get seasonProgrammesMenuSubtitle;

  /// Title of the season programmes hub
  ///
  /// In en, this message translates to:
  /// **'Season programmes'**
  String get seasonProgrammesTitle;

  /// Intro on the season programmes hub
  ///
  /// In en, this message translates to:
  /// **'Set the default services for a location, then open a season. You can create the season post or attach one that already exists. Creating a season makes the season and service posts. Dated posts can be added now, or on the next morning fill.'**
  String get seasonProgrammesIntro;

  /// Empty state title when there are no locations to programme
  ///
  /// In en, this message translates to:
  /// **'No locations yet'**
  String get seasonProgrammesEmptyTitle;

  /// Empty state body when there are no locations to programme
  ///
  /// In en, this message translates to:
  /// **'Add a location in Admin Tools before setting up seasons.'**
  String get seasonProgrammesEmptyBody;

  /// Shown when someone who is not an area admin opens season programmes
  ///
  /// In en, this message translates to:
  /// **'Season programmes are for area admins.'**
  String get seasonProgrammesNotAllowed;

  /// Loading message on season programme pages
  ///
  /// In en, this message translates to:
  /// **'Loading season programmes…'**
  String get seasonProgrammesLoading;

  /// Error title when season programmes fail to load
  ///
  /// In en, this message translates to:
  /// **'Could not load season programmes'**
  String get seasonProgrammesLoadFailed;

  /// Location card when it has no default services
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get seasonProgrammesNotSetUp;

  /// How many default services a location has
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service} other{{count} services}}'**
  String seasonProgrammesServiceCount(int count);

  /// How many seasons a location has
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No seasons} =1{1 season} other{{count} seasons}}'**
  String seasonProgrammesSeasonCount(int count);

  /// Section title for a location's default service package
  ///
  /// In en, this message translates to:
  /// **'Default services'**
  String get seasonProgrammesDefaults;

  /// Button that opens the default service editor
  ///
  /// In en, this message translates to:
  /// **'Edit defaults'**
  String get seasonProgrammesEditDefaults;

  /// Button that starts the season wizard
  ///
  /// In en, this message translates to:
  /// **'New season'**
  String get seasonProgrammesNewSeason;

  /// Section title for seasons at a location
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get seasonProgrammesSeasons;

  /// Empty seasons list
  ///
  /// In en, this message translates to:
  /// **'No seasons yet. Create one to add the season and service posts.'**
  String get seasonProgrammesNoSeasons;

  /// Explains that a season needs a location root post
  ///
  /// In en, this message translates to:
  /// **'Choose the location\'s root post before starting a season.'**
  String get seasonProgrammesNeedRoot;

  /// Empty state title when the package has no location root post
  ///
  /// In en, this message translates to:
  /// **'Location root needed'**
  String get seasonProgrammesMissingRootTitle;

  /// Empty state body when the package has no location root post
  ///
  /// In en, this message translates to:
  /// **'Pick the undated post that years sit under in Edit defaults. Create that post as a normal period parent first if it is not there yet.'**
  String get seasonProgrammesMissingRootBody;

  /// Field label for the undated post that years sit under
  ///
  /// In en, this message translates to:
  /// **'Location root post'**
  String get seasonProgrammesRootPost;

  /// Help text for the location root post field
  ///
  /// In en, this message translates to:
  /// **'The undated post that years sit under. Create that post, and each year, as normal posts first.'**
  String get seasonProgrammesRootHelp;

  /// Dropdown hint when there is no post to use as the location root
  ///
  /// In en, this message translates to:
  /// **'No period parent posts found'**
  String get seasonProgrammesNoRootChoice;

  /// Empty state title when there are no period parents to pick as the location root
  ///
  /// In en, this message translates to:
  /// **'No root posts yet'**
  String get seasonProgrammesMissingRootChoiceTitle;

  /// Empty state body when there are no period parents to pick as the location root
  ///
  /// In en, this message translates to:
  /// **'Create an undated period parent post for this location, then come back to choose it as the root.'**
  String get seasonProgrammesMissingRootChoiceBody;

  /// Section title for the lines in a package or season
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get seasonProgrammesServices;

  /// Button that adds a service line
  ///
  /// In en, this message translates to:
  /// **'Add service'**
  String get seasonProgrammesAddService;

  /// Empty service list
  ///
  /// In en, this message translates to:
  /// **'Add the services this location repeats, such as Sunday or midweek.'**
  String get seasonProgrammesNoServices;

  /// Save button on season programme editors
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get seasonProgrammesSave;

  /// Progress title while a season programme saves
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get seasonProgrammesSaving;

  /// Error when a season programme save fails
  ///
  /// In en, this message translates to:
  /// **'Could not save'**
  String get seasonProgrammesSaveFailed;

  /// Confirmation after a season programme saves
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get seasonProgrammesSaved;

  /// Field label for the service's post tag
  ///
  /// In en, this message translates to:
  /// **'Post tag'**
  String get seasonProgrammesPostTag;

  /// Field label for the template used to create dated posts
  ///
  /// In en, this message translates to:
  /// **'Day template'**
  String get seasonProgrammesDayTemplate;

  /// Field label for the weekdays a service runs
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get seasonProgrammesDays;

  /// Field label for how many weeks of dates to keep filled
  ///
  /// In en, this message translates to:
  /// **'Weeks ahead'**
  String get seasonProgrammesWeeksAhead;

  /// Horizon length shown on a service line
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String seasonProgrammesWeeksValue(int count);

  /// Switch on a default service that the wizard starts with ticked
  ///
  /// In en, this message translates to:
  /// **'Include in the next season'**
  String get seasonProgrammesIncludeNext;

  /// Switch on a season service that the daily job fills
  ///
  /// In en, this message translates to:
  /// **'Creating dates'**
  String get seasonProgrammesCreatingDates;

  /// Title when editing one service line
  ///
  /// In en, this message translates to:
  /// **'Edit service'**
  String get seasonProgrammesEditService;

  /// Title when adding one service line
  ///
  /// In en, this message translates to:
  /// **'New service'**
  String get seasonProgrammesNewService;

  /// Validation when a service has no post tag
  ///
  /// In en, this message translates to:
  /// **'Choose a post tag'**
  String get seasonProgrammesChooseTag;

  /// Validation when a service has no day template
  ///
  /// In en, this message translates to:
  /// **'Choose a day template'**
  String get seasonProgrammesChooseTemplate;

  /// Validation when a service has no weekday
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day'**
  String get seasonProgrammesChooseDay;

  /// Validation when a service reuses a post tag
  ///
  /// In en, this message translates to:
  /// **'That post tag is already on this list'**
  String get seasonProgrammesTagTaken;

  /// Shown when the day-template list is empty
  ///
  /// In en, this message translates to:
  /// **'No service templates for this location yet.'**
  String get seasonProgrammesNoTemplates;

  /// Removes a service that has not created a post yet
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get seasonProgrammesRemove;

  /// Shown when a service with an event-type post cannot be removed
  ///
  /// In en, this message translates to:
  /// **'This service already has a post. Turn it off to stop new dates.'**
  String get seasonProgrammesRemoveBlocked;

  /// Help text on an open season's service list
  ///
  /// In en, this message translates to:
  /// **'Turning a service off stops new dates. Posts already created stay.'**
  String get seasonProgrammesDisableHelp;

  /// Field label for the new season post's title
  ///
  /// In en, this message translates to:
  /// **'Season title'**
  String get seasonProgrammesSeasonTitle;

  /// Field label for the year post a season sits under
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get seasonProgrammesYear;

  /// Empty year list in the season wizard
  ///
  /// In en, this message translates to:
  /// **'This root post has no year posts yet. Create an undated period parent under it, then come back.'**
  String get seasonProgrammesNoYears;

  /// Empty state title when the location root has no year children
  ///
  /// In en, this message translates to:
  /// **'No year posts yet'**
  String get seasonProgrammesMissingYearTitle;

  /// Empty state body when the location root has no year children
  ///
  /// In en, this message translates to:
  /// **'Create an undated period parent under the location root for this year, then come back to start a season.'**
  String get seasonProgrammesMissingYearBody;

  /// Field label for the season start date
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get seasonProgrammesStart;

  /// Field label for the season end date
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get seasonProgrammesEnd;

  /// Hint on an empty season date field
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get seasonProgrammesChooseDate;

  /// Validation when a season ends before it starts
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date.'**
  String get seasonProgrammesBadDates;

  /// Validation when a new season overlaps an existing one
  ///
  /// In en, this message translates to:
  /// **'Those dates overlap another season at this location.'**
  String get seasonProgrammesOverlap;

  /// Validation when a new season has no enabled service
  ///
  /// In en, this message translates to:
  /// **'Turn on at least one service.'**
  String get seasonProgrammesNeedService;

  /// Validation when a season title is empty
  ///
  /// In en, this message translates to:
  /// **'Give the season a title.'**
  String get seasonProgrammesNeedTitle;

  /// Validation when a season has no year post
  ///
  /// In en, this message translates to:
  /// **'Choose the year this season sits under.'**
  String get seasonProgrammesNeedYear;

  /// Button that creates the season and its service posts
  ///
  /// In en, this message translates to:
  /// **'Create season'**
  String get seasonProgrammesCreate;

  /// Progress title while the season wizard creates posts
  ///
  /// In en, this message translates to:
  /// **'Creating the season…'**
  String get seasonProgrammesCreating;

  /// Error when the season wizard fails
  ///
  /// In en, this message translates to:
  /// **'Could not create the season'**
  String get seasonProgrammesCreateFailed;

  /// Shows the scheduled job's last error on a season
  ///
  /// In en, this message translates to:
  /// **'Last fill problem: {message}'**
  String seasonProgrammesLastError(String message);

  /// Opens one season from the location list
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get seasonProgrammesOpen;

  /// Optional template that creates the undated event-type post
  ///
  /// In en, this message translates to:
  /// **'Container template'**
  String get seasonProgrammesContainerTemplate;

  /// Explains the line's container template override
  ///
  /// In en, this message translates to:
  /// **'Optional. Overrides the template on the post tag. Leave this empty to use the tag\'s template, or the tag name when that is empty too.'**
  String get seasonProgrammesContainerTemplateHelp;

  /// Clears a line's container template override
  ///
  /// In en, this message translates to:
  /// **'Use the post tag\'s template'**
  String get seasonProgrammesTagDefault;

  /// Start date can fall in the year before the year post
  ///
  /// In en, this message translates to:
  /// **'A winter season can start in December of the previous year. The year post is only where this season is filed.'**
  String get seasonProgrammesWinterHelp;

  /// The undated post this season is filed as
  ///
  /// In en, this message translates to:
  /// **'Season post'**
  String get seasonProgrammesSeasonPost;

  /// Create a season or event-type post instead of attaching one
  ///
  /// In en, this message translates to:
  /// **'Create new'**
  String get seasonProgrammesCreatePost;

  /// Link a season or event-type post that already exists
  ///
  /// In en, this message translates to:
  /// **'Attach existing'**
  String get seasonProgrammesAttachPost;

  /// Shown when a year has nothing that can be attached as the season
  ///
  /// In en, this message translates to:
  /// **'This year has no undated period posts to attach. Create the season post, or add one under the year first.'**
  String get seasonProgrammesNoSeasonChildren;

  /// Attach mode needs a post
  ///
  /// In en, this message translates to:
  /// **'Choose the season post to attach.'**
  String get seasonProgrammesNeedSeasonPost;

  /// Attach target is missing
  ///
  /// In en, this message translates to:
  /// **'That post could not be found.'**
  String get seasonProgrammesAttachRefusedMissing;

  /// Attach target is dated or not a period parent
  ///
  /// In en, this message translates to:
  /// **'Only an undated period post can be attached.'**
  String get seasonProgrammesAttachRefusedKind;

  /// Season post parent is not the chosen year
  ///
  /// In en, this message translates to:
  /// **'That post is not under the chosen year. Open it and set Related so it sits under that year, then try again.'**
  String get seasonProgrammesAttachRefusedParent;

  /// Event-type post parent is not the season post
  ///
  /// In en, this message translates to:
  /// **'That post is not under this season. Open it and set Related so it sits under the season post, then try again.'**
  String get seasonProgrammesAttachRefusedEventParent;

  /// Create or attach the container for one service
  ///
  /// In en, this message translates to:
  /// **'Event-type post'**
  String get seasonProgrammesEventTypePost;

  /// Nothing to attach as an event-type container
  ///
  /// In en, this message translates to:
  /// **'No undated period posts under this season yet.'**
  String get seasonProgrammesNoEventTypes;

  /// An event-type link that is not one of the season's undated children
  ///
  /// In en, this message translates to:
  /// **'The current post is not in this list. It stays linked until you choose another or create a new one.'**
  String get seasonProgrammesEventTypeKept;

  /// Attach mode on a service needs a post under the season
  ///
  /// In en, this message translates to:
  /// **'Choose the event-type post to attach.'**
  String get seasonProgrammesNeedEventType;

  /// Attach does not move or rewrite dated children
  ///
  /// In en, this message translates to:
  /// **'Attaching leaves dates already on that post as they are.'**
  String get seasonProgrammesAttachKeepsChildren;

  /// Changing templates does not rewrite existing dated posts
  ///
  /// In en, this message translates to:
  /// **'A new day template applies to dates created from now on. Dates already on the post stay.'**
  String get seasonProgrammesTemplateFutureOnly;

  /// Opens the season wiring editor
  ///
  /// In en, this message translates to:
  /// **'Edit season'**
  String get seasonProgrammesEditSeason;

  /// Saves year, dates, and which posts are linked
  ///
  /// In en, this message translates to:
  /// **'Save season'**
  String get seasonProgrammesSaveSeason;

  /// Changing the season post does not move event-type lines
  ///
  /// In en, this message translates to:
  /// **'Services stay linked to their current posts. Open a service to attach a post under this season.'**
  String get seasonProgrammesSeasonMoved;

  /// Wizard/edit choice to leave the current season post linked
  ///
  /// In en, this message translates to:
  /// **'Keep current'**
  String get seasonProgrammesKeepSeasonPost;

  /// Checkbox on the new-season form to fill dated posts immediately
  ///
  /// In en, this message translates to:
  /// **'Create the next {weeks} now'**
  String seasonProgrammesFillNow(String weeks);

  /// Helper under the Fill now checkbox
  ///
  /// In en, this message translates to:
  /// **'Dated posts use the same window as the morning fill, including today. A season that has not reached that window stays empty until it does. Leave this off to wait for the next morning.'**
  String get seasonProgrammesFillNowHelp;

  /// Progress while the fill callable creates dated posts
  ///
  /// In en, this message translates to:
  /// **'Creating the dates…'**
  String get seasonProgrammesFilling;

  /// Error when Fill now fails after the season or service was saved
  ///
  /// In en, this message translates to:
  /// **'The season was saved, but the dates could not be created. They can still appear on the next morning fill.'**
  String get seasonProgrammesFillFailed;

  /// Season detail action that creates missing dated posts immediately
  ///
  /// In en, this message translates to:
  /// **'Fill now'**
  String get seasonProgrammesFillNowButton;

  /// Optional default template for a season event-type post
  ///
  /// In en, this message translates to:
  /// **'Container template'**
  String get managePostTagsContainerTemplate;

  /// Explains the post tag container template
  ///
  /// In en, this message translates to:
  /// **'Used when a season creates this tag\'s event-type post. Empty uses the tag name. A season service can override this.'**
  String get managePostTagsContainerTemplateHelp;

  /// Clears the post tag's container template
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get managePostTagsContainerTemplateNone;

  /// Section and page title for cell-group surveys
  ///
  /// In en, this message translates to:
  /// **'Surveys'**
  String get surveysTitle;

  /// Button on a cell group that opens its surveys
  ///
  /// In en, this message translates to:
  /// **'Open surveys'**
  String get surveysOpen;

  /// Button for Leaders who are not this group's leaders
  ///
  /// In en, this message translates to:
  /// **'Review shared surveys'**
  String get surveysReviewShared;

  /// Survey card on a cell group for its leaders and area admins
  ///
  /// In en, this message translates to:
  /// **'Ask this group for written answers and see who has replied. People answer from Personal.'**
  String get surveysGroupManageHint;

  /// Survey card for a Leader who does not lead this group
  ///
  /// In en, this message translates to:
  /// **'When a survey is shared, Leaders can read the answers here.'**
  String get surveysGroupReviewHint;

  /// Short line on a cell group for people who only answer
  ///
  /// In en, this message translates to:
  /// **'Surveys assigned to you are on Personal.'**
  String get surveysGroupMemberHint;

  /// Empty title on a cell group's survey list
  ///
  /// In en, this message translates to:
  /// **'No surveys yet'**
  String get surveysEmptyTitle;

  /// Empty body on a cell group's survey list
  ///
  /// In en, this message translates to:
  /// **'Ask the group for written answers. Each person replies from Personal.'**
  String get surveysEmptyBody;

  /// Creates a cell-group survey
  ///
  /// In en, this message translates to:
  /// **'New survey'**
  String get surveysNew;

  /// Opens the survey editor
  ///
  /// In en, this message translates to:
  /// **'Edit survey'**
  String get surveysEdit;

  /// Saves a survey
  ///
  /// In en, this message translates to:
  /// **'Save survey'**
  String get surveysSave;

  /// Progress while a survey is saved
  ///
  /// In en, this message translates to:
  /// **'Saving survey…'**
  String get surveysSaving;

  /// Error when creating or updating a survey fails
  ///
  /// In en, this message translates to:
  /// **'The survey could not be saved.'**
  String get surveysSaveFailed;

  /// Deletes a survey and its replies
  ///
  /// In en, this message translates to:
  /// **'Delete survey'**
  String get surveysDelete;

  /// Confirm title before deleting a survey
  ///
  /// In en, this message translates to:
  /// **'Delete this survey?'**
  String get surveysDeleteConfirmTitle;

  /// Confirm body before deleting a survey
  ///
  /// In en, this message translates to:
  /// **'The questions and every reply will be removed.'**
  String get surveysDeleteConfirmBody;

  /// Survey title field
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get surveysTitleLabel;

  /// Survey description field
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get surveysDescriptionLabel;

  /// Helper for the survey description
  ///
  /// In en, this message translates to:
  /// **'What this is about. You can leave this empty when the posts already say it.'**
  String get surveysDescriptionHint;

  /// Section of written questions
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get surveysQuestionsTitle;

  /// Label for one question field
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get surveysQuestionLabel;

  /// Placeholder for a question field
  ///
  /// In en, this message translates to:
  /// **'Write the question'**
  String get surveysQuestionHint;

  /// Adds another written question
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get surveysAddQuestion;

  /// Removes one question
  ///
  /// In en, this message translates to:
  /// **'Remove question'**
  String get surveysRemoveQuestion;

  /// Validation when the survey title is empty
  ///
  /// In en, this message translates to:
  /// **'Add a title.'**
  String get surveysNeedTitle;

  /// Validation when a question is missing or blank
  ///
  /// In en, this message translates to:
  /// **'Add at least one question.'**
  String get surveysNeedQuestion;

  /// Validation when a choice or ranking question is missing options
  ///
  /// In en, this message translates to:
  /// **'Choice and ranking questions need at least two options, each with a label.'**
  String get surveysNeedOptions;

  /// Label for the survey question answer type
  ///
  /// In en, this message translates to:
  /// **'Answer type'**
  String get surveysQuestionTypeLabel;

  /// Question type: a short written answer
  ///
  /// In en, this message translates to:
  /// **'Short text'**
  String get surveysTypeShortText;

  /// Question type: a formatted longer answer
  ///
  /// In en, this message translates to:
  /// **'Longer answer'**
  String get surveysTypeLongText;

  /// Question type: pick one option
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get surveysTypeSingleChoice;

  /// Question type: pick one or more options
  ///
  /// In en, this message translates to:
  /// **'Choose several'**
  String get surveysTypeMultiChoice;

  /// Question type: reorder the options
  ///
  /// In en, this message translates to:
  /// **'Rank these'**
  String get surveysTypeRanking;

  /// Label for one choice or ranking option
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get surveysOptionLabel;

  /// Placeholder for a choice or ranking option
  ///
  /// In en, this message translates to:
  /// **'Write the option'**
  String get surveysOptionHint;

  /// Adds another choice or ranking option
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get surveysAddOption;

  /// Removes one choice or ranking option
  ///
  /// In en, this message translates to:
  /// **'Remove option'**
  String get surveysRemoveOption;

  /// Hint on a ranking question
  ///
  /// In en, this message translates to:
  /// **'Drag to put these in your order.'**
  String get surveysRankingHint;

  /// Validation when every question is optional
  ///
  /// In en, this message translates to:
  /// **'Keep at least one question required.'**
  String get surveysNeedRequiredQuestion;

  /// Switch label when a survey question must be answered
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get surveysQuestionRequired;

  /// Label on an optional survey question
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get surveysQuestionOptional;

  /// Editor flag that unlocks submitted survey answers
  ///
  /// In en, this message translates to:
  /// **'Let people submit again'**
  String get surveysAllowResubmitTitle;

  /// Editor subtitle when resubmit is on
  ///
  /// In en, this message translates to:
  /// **'People who already submitted can edit their answers and submit again.'**
  String get surveysAllowResubmitOnDetail;

  /// Editor subtitle when resubmit is off
  ///
  /// In en, this message translates to:
  /// **'Submitted answers stay locked.'**
  String get surveysAllowResubmitOffDetail;

  /// Confirm title when saving an edited survey
  ///
  /// In en, this message translates to:
  /// **'Unlock submissions?'**
  String get surveysUnlockPromptTitle;

  /// Confirm body when saving an edited survey
  ///
  /// In en, this message translates to:
  /// **'People who already submitted can edit their answers and will need to submit again. Leave them as they are to keep the switch on this page.'**
  String get surveysUnlockPromptBody;

  /// Confirm action that lets people submit a survey again
  ///
  /// In en, this message translates to:
  /// **'Unlock submissions'**
  String get surveysUnlockPromptUnlock;

  /// Confirm action that keeps the current submission lock
  ///
  /// In en, this message translates to:
  /// **'Leave them as they are'**
  String get surveysUnlockPromptLeave;

  /// Recipient section title
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get surveysPeopleTitle;

  /// How many people are on a survey
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No one selected} =1{1 person} other{{count} people}}'**
  String surveysPeopleCount(int count);

  /// Opens the people picker for survey recipients
  ///
  /// In en, this message translates to:
  /// **'Change people'**
  String get surveysChangePeople;

  /// Optional posts a survey points at
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get surveysPostsTitle;

  /// Helper under the posts section
  ///
  /// In en, this message translates to:
  /// **'Optional. A post tag helps you find them.'**
  String get surveysPostsHint;

  /// Opens the post picker
  ///
  /// In en, this message translates to:
  /// **'Choose posts'**
  String get surveysChoosePosts;

  /// Shown when a survey has no posts
  ///
  /// In en, this message translates to:
  /// **'No posts attached'**
  String get surveysNoPosts;

  /// Optional due date section
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get surveysDueTitle;

  /// Shown when a survey has no due date
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get surveysDueNone;

  /// Due date on a survey card
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String surveysDueOn(String date);

  /// Explains that a due date does not lock replies
  ///
  /// In en, this message translates to:
  /// **'People can still reply after this date.'**
  String get surveysDueLate;

  /// Opens the due date picker
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get surveysChooseDate;

  /// Removes the due date
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get surveysClearDate;

  /// Chip when the due date is before today
  ///
  /// In en, this message translates to:
  /// **'Past due'**
  String get surveysPastDue;

  /// Switch that lets every Leader read replies
  ///
  /// In en, this message translates to:
  /// **'Share answers'**
  String get surveysShareTitle;

  /// Chip when answers are shared with every Leader
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get surveysSharedChip;

  /// Share switch off, shown to the people running the survey
  ///
  /// In en, this message translates to:
  /// **'The group\'s leaders can read the answers. Other Leaders cannot.'**
  String get surveysShareOffDetail;

  /// Share switch on, shown to the people running the survey
  ///
  /// In en, this message translates to:
  /// **'The group\'s leaders can read the answers, and so can every Leader.'**
  String get surveysShareOnDetail;

  /// Share setting shown to the person answering, when sharing is off
  ///
  /// In en, this message translates to:
  /// **'The leaders of this cell group can read your answers.'**
  String get surveysShareRespondentOff;

  /// Share setting shown to the person answering, when sharing is on
  ///
  /// In en, this message translates to:
  /// **'The leaders of this cell group can read your answers, and so can every Leader.'**
  String get surveysShareRespondentOn;

  /// Switch that lets people on the survey read each other's submitted answers
  ///
  /// In en, this message translates to:
  /// **'Members can read submissions'**
  String get surveysShareWithMembersTitle;

  /// Member-share switch off, shown to the people running the survey
  ///
  /// In en, this message translates to:
  /// **'People on this survey cannot read each other\'s answers.'**
  String get surveysShareWithMembersOffDetail;

  /// Member-share switch on, shown to the people running the survey
  ///
  /// In en, this message translates to:
  /// **'After someone submits, they can read other people\'s submitted answers. Drafts stay private.'**
  String get surveysShareWithMembersOnDetail;

  /// Member-share setting shown to the person answering, when it is off
  ///
  /// In en, this message translates to:
  /// **'Other people on this survey cannot read your answers.'**
  String get surveysShareWithMembersRespondentOff;

  /// Member-share setting shown to the person answering, when it is on
  ///
  /// In en, this message translates to:
  /// **'After you submit, you can read other people\'s submitted answers. Other people who have submitted can also read yours.'**
  String get surveysShareWithMembersRespondentOn;

  /// Chip when people on the survey can read submitted answers
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get surveysShareWithMembersChip;

  /// List of other people whose submitted answers this person can read
  ///
  /// In en, this message translates to:
  /// **'Submitted answers'**
  String get surveysPeerSubmissionsTitle;

  /// Empty peer submissions list after this person has submitted
  ///
  /// In en, this message translates to:
  /// **'No one else has submitted yet.'**
  String get surveysPeerSubmissionsEmpty;

  /// Shown when member sharing is on and this person has not submitted
  ///
  /// In en, this message translates to:
  /// **'Submit first to read other people\'s answers.'**
  String get surveysPeerSubmissionsNeedSubmit;

  /// Shown to an area admin or Leader who cannot open reply text
  ///
  /// In en, this message translates to:
  /// **'Answers stay with the group\'s leaders. Turn on sharing to read them.'**
  String get surveysPrivateToLeaders;

  /// How many people have submitted a survey
  ///
  /// In en, this message translates to:
  /// **'{submitted} of {total} submitted'**
  String surveysSubmittedCount(int submitted, int total);

  /// A placeholder recipient cannot sign in yet
  ///
  /// In en, this message translates to:
  /// **'Waiting for an account'**
  String get surveysWaitingForAccount;

  /// Recipient has not opened a draft
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get surveysNotStarted;

  /// Recipient saved a draft and has not submitted
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get surveysStarted;

  /// Recipient has submitted and locked their answers
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get surveysSubmitted;

  /// Page that lists who submitted a survey
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get surveysReviewTitle;

  /// A submitted question that was left blank
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get surveysNoAnswer;

  /// Personal shortcut and inbox title
  ///
  /// In en, this message translates to:
  /// **'Your surveys'**
  String get surveysYourSurveys;

  /// Personal shortcut subtitle for surveys
  ///
  /// In en, this message translates to:
  /// **'Questions asked of you'**
  String get surveysYourSurveysSubtitle;

  /// Personal shortcut subtitle when the person can also manage or review surveys
  ///
  /// In en, this message translates to:
  /// **'Answer, and the surveys you run'**
  String get surveysPersonalHomeSubtitle;

  /// Personal Surveys section of surveys assigned to this person
  ///
  /// In en, this message translates to:
  /// **'To answer'**
  String get surveysAssignedTitle;

  /// Personal Surveys section of surveys this person manages
  ///
  /// In en, this message translates to:
  /// **'Surveys you run'**
  String get surveysManagedTitle;

  /// Personal Surveys section of shared surveys a Leader can review
  ///
  /// In en, this message translates to:
  /// **'Shared with Leaders'**
  String get surveysSharedReviewTitle;

  /// Empty Personal Surveys page when the person can create a survey
  ///
  /// In en, this message translates to:
  /// **'Ask a cell group for written answers. People reply from Personal.'**
  String get surveysPersonalEmptyManageBody;

  /// Title of the cell-group picker when starting a survey from Personal
  ///
  /// In en, this message translates to:
  /// **'Choose a cell group'**
  String get surveysChooseGroup;

  /// Search hint on the survey cell-group picker
  ///
  /// In en, this message translates to:
  /// **'Search groups'**
  String get surveysChooseGroupSearch;

  /// Empty or helper copy on the survey cell-group picker
  ///
  /// In en, this message translates to:
  /// **'Pick the group this survey belongs to.'**
  String get surveysChooseGroupHint;

  /// Empty search on the survey cell-group picker
  ///
  /// In en, this message translates to:
  /// **'No groups match'**
  String get surveysNoGroupsMatch;

  /// Empty title when no survey is assigned
  ///
  /// In en, this message translates to:
  /// **'Nothing to answer'**
  String get surveysInboxEmptyTitle;

  /// Empty body when no survey is assigned
  ///
  /// In en, this message translates to:
  /// **'When a cell group asks you for written answers, they show up here.'**
  String get surveysInboxEmptyBody;

  /// Chip for a survey the person has started
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get surveysDraft;

  /// Saves answers without locking them
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get surveysSaveDraft;

  /// Confirmation after a draft is saved
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get surveysDraftSaved;

  /// Locks the person's answers
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get surveysSubmit;

  /// Confirm title before locking answers
  ///
  /// In en, this message translates to:
  /// **'Submit your answers?'**
  String get surveysSubmitConfirmTitle;

  /// Confirm body before locking answers
  ///
  /// In en, this message translates to:
  /// **'You won\'t be able to change them after this.'**
  String get surveysSubmitConfirmBody;

  /// Confirm body before submit while resubmit is allowed
  ///
  /// In en, this message translates to:
  /// **'You can still edit and submit again while this survey is unlocked.'**
  String get surveysSubmitConfirmBodyUnlocked;

  /// Names blank optional questions in the submit confirm
  ///
  /// In en, this message translates to:
  /// **'These optional questions are empty.'**
  String get surveysSubmitEmptyIntro;

  /// Shown when submit is blocked by an empty required question
  ///
  /// In en, this message translates to:
  /// **'Fill every required question before you submit.'**
  String get surveysSubmitNeedRequired;

  /// Shown after a person submits
  ///
  /// In en, this message translates to:
  /// **'Submitted. These answers are locked.'**
  String get surveysSubmittedLocked;

  /// Shown when a submitted survey is unlocked for another submit
  ///
  /// In en, this message translates to:
  /// **'This survey was updated. Check your answers and submit again.'**
  String get surveysResubmitBanner;

  /// Shown after submit while the survey stays unlocked
  ///
  /// In en, this message translates to:
  /// **'Submitted. You can still edit and submit again.'**
  String get surveysSubmittedCanEdit;

  /// Placeholder for an answer field
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get surveysAnswerHint;

  /// Progress while surveys load
  ///
  /// In en, this message translates to:
  /// **'Loading surveys…'**
  String get surveysLoading;

  /// Post picker title
  ///
  /// In en, this message translates to:
  /// **'Choose posts'**
  String get surveysSelectPostsTitle;

  /// Search hint on the post picker
  ///
  /// In en, this message translates to:
  /// **'Search posts'**
  String get surveysSelectPostsSearch;

  /// Clears the post-tag filter on the post picker
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get surveysAllTags;

  /// Empty post picker
  ///
  /// In en, this message translates to:
  /// **'No posts match'**
  String get surveysNoPostsMatch;

  /// Closes the post picker and keeps the selection
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get surveysDone;

  /// Section of posts already chosen, including ones outside the date window
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get surveysPostsSelected;

  /// Error when a draft or submit fails
  ///
  /// In en, this message translates to:
  /// **'Those answers could not be saved.'**
  String get surveysAnswerFailed;

  /// Removes one attached post from a survey
  ///
  /// In en, this message translates to:
  /// **'Remove post'**
  String get surveysRemovePost;

  /// Recipient whose profile could not be loaded
  ///
  /// In en, this message translates to:
  /// **'Unknown person'**
  String get surveysUnknownPerson;

  /// Shown when the post picker is already at the survey limit
  ///
  /// In en, this message translates to:
  /// **'You can attach up to 12 posts.'**
  String get surveysPostLimit;

  /// Shown when the signed-in person is not a recipient
  ///
  /// In en, this message translates to:
  /// **'This survey is not assigned to you.'**
  String get surveysNotAssigned;

  /// Shown when a signed-in person opens a survey they cannot answer or review
  ///
  /// In en, this message translates to:
  /// **'This survey is not available.'**
  String get surveysCannotOpen;

  /// Review-page button that push-reminds unsubmitted recipients
  ///
  /// In en, this message translates to:
  /// **'Remind people who have not submitted'**
  String get surveysRemind;

  /// Confirm title before sending a survey reminder push
  ///
  /// In en, this message translates to:
  /// **'Remind people who have not submitted?'**
  String get surveysRemindConfirmTitle;

  /// Confirm body before sending a survey reminder push
  ///
  /// In en, this message translates to:
  /// **'People who have not submitted get a notification. Placeholders and people without notifications cannot be reached.'**
  String get surveysRemindConfirmBody;

  /// Progress title while a survey reminder is sending
  ///
  /// In en, this message translates to:
  /// **'Sending reminders…'**
  String get surveysRemindSending;

  /// Error when a survey reminder push fails
  ///
  /// In en, this message translates to:
  /// **'The reminder could not be sent.'**
  String get surveysRemindFailed;

  /// Shown when a reminder finds no unsubmitted linked recipients
  ///
  /// In en, this message translates to:
  /// **'Everyone who can answer has already submitted.'**
  String get surveysRemindNone;

  /// Result after a survey reminder, including people who could not be reached
  ///
  /// In en, this message translates to:
  /// **'Reminded {reached, plural, =0{nobody} =1{1 person} other{{reached} people}}. {unreachable, plural, =0{Everyone who still needs to answer could be reached.} =1{1 person could not be reached.} other{{unreachable} people could not be reached.}}'**
  String surveysRemindResult(int reached, int unreachable);

  /// Review-page button that opens the answer form read-only
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get surveysPreview;

  /// Banner on the manager preview of the survey answer form
  ///
  /// In en, this message translates to:
  /// **'This is what people see when they answer. Preview does not save a draft or submit.'**
  String get surveysPreviewBanner;

  /// Tooltip and semantics for opening one person's survey answers
  ///
  /// In en, this message translates to:
  /// **'View answers'**
  String get surveysViewAnswers;

  /// Shown if a person-answers page is opened before that person has started
  ///
  /// In en, this message translates to:
  /// **'This person has not started, so there are no answers to open.'**
  String get surveysNotStartedNoAnswers;

  /// Shown when the viewer cannot open that person's survey answers
  ///
  /// In en, this message translates to:
  /// **'These answers are not available.'**
  String get surveysAnswersUnavailable;

  /// Title when a signed-in person opens a permalink they are not allowed to use
  ///
  /// In en, this message translates to:
  /// **'You cannot open this page'**
  String get permalinkRoleDeniedTitle;

  /// Denied copy when a signed-in non-leader opens a create-post permalink
  ///
  /// In en, this message translates to:
  /// **'Only leaders can create posts from this link.'**
  String get permalinkCreatePostDenied;

  /// Control that copies a create-post or edit-post permalink
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get permalinkCopyLink;

  /// Snack bar after copying a create-post or edit-post permalink
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get permalinkLinkCopied;

  /// Denied copy when a signed-in person who cannot edit opens a post edit permalink
  ///
  /// In en, this message translates to:
  /// **'Only the author or a contributor can edit this post.'**
  String get permalinkEditPostDenied;

  /// App bar title while opening a post edit permalink
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get editPostPageTitle;

  /// App bar title while starting a post from a template permalink
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get createPostPageTitle;

  /// App bar title while starting a cell-group meeting from a permalink
  ///
  /// In en, this message translates to:
  /// **'Add meeting'**
  String get createMeetingPageTitle;

  /// Progress message while a create-post permalink loads its template
  ///
  /// In en, this message translates to:
  /// **'Starting the new post…'**
  String get createPostLoading;

  /// Shown when /posts/new is opened without a template query
  ///
  /// In en, this message translates to:
  /// **'This link needs a template before a post can be created.'**
  String get createPostMissingTemplate;

  /// Shown when a create-post permalink names a template that does not exist
  ///
  /// In en, this message translates to:
  /// **'This template could not be found.'**
  String get createPostTemplateMissing;

  /// Shown when /posts/new names a cellGroup that does not exist
  ///
  /// In en, this message translates to:
  /// **'This cell group could not be found.'**
  String get createPostCellGroupMissing;

  /// Shown when /posts/new names a parent post that does not exist
  ///
  /// In en, this message translates to:
  /// **'This parent post could not be found.'**
  String get createPostParentMissing;

  /// Error title when a create-post permalink fails to load
  ///
  /// In en, this message translates to:
  /// **'Could not start this post'**
  String get createPostLoadErrorTitle;

  /// Shown when a meeting permalink names a group that does not exist
  ///
  /// In en, this message translates to:
  /// **'This cell group could not be found.'**
  String get createMeetingGroupMissing;

  /// Shown when a meeting permalink is opened before parent and template are set
  ///
  /// In en, this message translates to:
  /// **'This group is not set up for meeting posts yet.'**
  String get createMeetingSetupMissing;

  /// Create-draft tab for title, details, and when / where
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get postDraftTabHeader;

  /// Create-draft tab that previews the About write-up
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get postDraftTabInfo;

  /// Create-draft tab for date, location, and the running order
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get postDraftTabSchedule;

  /// Create-draft tab for photos and videos
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get postDraftTabMedia;

  /// Cover action that opens the short draft edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get postDraftEdit;

  /// Primary save action on the create-post draft
  ///
  /// In en, this message translates to:
  /// **'Save New Post'**
  String get postDraftSaveNew;

  /// Title of the short create-draft edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit draft'**
  String get postDraftEditSheetTitle;

  /// Subtitle of the short create-draft edit sheet
  ///
  /// In en, this message translates to:
  /// **'Update the write-up, schedule, and photos'**
  String get postDraftEditSheetSubtitle;

  /// Progress title while a new post is saved
  ///
  /// In en, this message translates to:
  /// **'Uploading Post'**
  String get postDraftUploadingTitle;

  /// First save step while a new post is created
  ///
  /// In en, this message translates to:
  /// **'Creating post…'**
  String get postDraftCreating;

  /// Error title when saving a new post fails
  ///
  /// In en, this message translates to:
  /// **'Could not upload post'**
  String get postDraftUploadFailed;

  /// Save step that writes author and contributor links
  ///
  /// In en, this message translates to:
  /// **'Updating involvement…'**
  String get postDraftUpdatingInvolvement;

  /// Save step that sends broadcast and schedule notifications
  ///
  /// In en, this message translates to:
  /// **'Sending notifications…'**
  String get postDraftSendingNotifications;

  /// Header section for title and subtitle on the create draft
  ///
  /// In en, this message translates to:
  /// **'Basics'**
  String get postDraftBasics;

  /// Title field label on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get postDraftTitleLabel;

  /// Title field hint on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'Make it snappy!'**
  String get postDraftTitleHint;

  /// Subtitle field label on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get postDraftSubtitleLabel;

  /// Subtitle field hint on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'A short description of the post'**
  String get postDraftSubtitleHint;

  /// Quiet label for the template subtitle pool under Basics
  ///
  /// In en, this message translates to:
  /// **'Template subtitles'**
  String get postDraftTemplateSubtitles;

  /// Quiet label for the template cover pool under Basics
  ///
  /// In en, this message translates to:
  /// **'Template cover'**
  String get postDraftTemplateCover;

  /// Dropdown label for template subtitle choices
  ///
  /// In en, this message translates to:
  /// **'Select a subtitle'**
  String get postDraftSelectSubtitle;

  /// Picks a random template subtitle or cover
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get postDraftRandom;

  /// Quiet Header row when the draft has no date yet
  ///
  /// In en, this message translates to:
  /// **'Tap to set date, time, and location'**
  String get postDraftWhenWhereHint;

  /// When line on the Header row before a date is chosen
  ///
  /// In en, this message translates to:
  /// **'No date set'**
  String get postDraftNoDate;

  /// When line suffix for an all-day create draft
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get postDraftAllDay;

  /// Where line when the draft is marked online
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get postDraftWhenWhereOnline;

  /// Header section title for speakers on the create draft
  ///
  /// In en, this message translates to:
  /// **'Speakers'**
  String get postDraftSpeakers;

  /// Header section title for contributors on the create draft
  ///
  /// In en, this message translates to:
  /// **'Contributors'**
  String get postDraftContributors;

  /// Empty contributors state on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'No contributors added yet'**
  String get postDraftNoContributors;

  /// Contributor count under the avatar stack on the create draft
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 contributor} other{{count} contributors}}'**
  String postDraftContributorCount(int count);

  /// Header section for usual people on an upcoming create draft
  ///
  /// In en, this message translates to:
  /// **'Expected attendees'**
  String get postDraftExpectedAttendees;

  /// One-line helper under expected attendees on the create draft
  ///
  /// In en, this message translates to:
  /// **'Usual people for this meeting.'**
  String get postDraftExpectedHelper;

  /// Empty expected-attendees state on the create draft
  ///
  /// In en, this message translates to:
  /// **'None set yet'**
  String get postDraftNoneSet;

  /// Expected-attendee count on the create draft
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expected} other{{count} expected}}'**
  String postDraftExpectedCount(int count);

  /// Opens the expected-attendee people picker on the create draft
  ///
  /// In en, this message translates to:
  /// **'Manage expected attendees'**
  String get postDraftManageExpected;

  /// Secondary action that seeds expected people from linked cell groups
  ///
  /// In en, this message translates to:
  /// **'Fill from cell group'**
  String get postDraftFillFromCellGroup;

  /// Progress title while expected people are filled from cell groups
  ///
  /// In en, this message translates to:
  /// **'Filling from cell group…'**
  String get postDraftFillingFromCellGroup;

  /// Header section for attendance on a past-dated create draft
  ///
  /// In en, this message translates to:
  /// **'Who attended'**
  String get postDraftWhoAttended;

  /// One-line helper under Who attended on a past-dated create draft
  ///
  /// In en, this message translates to:
  /// **'This date is already in the past.'**
  String get postDraftWhoAttendedHelper;

  /// Empty who-attended state on a past-dated create draft
  ///
  /// In en, this message translates to:
  /// **'None selected yet'**
  String get postDraftNoneSelected;

  /// Attended count on a past-dated create draft
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attended} other{{count} attended}}'**
  String postDraftAttendedCount(int count);

  /// Opens the who-attended people picker on a past-dated create draft
  ///
  /// In en, this message translates to:
  /// **'Select who attended'**
  String get postDraftSelectWhoAttended;

  /// Collapsed More subtitle on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'Related posts and notify'**
  String get postDraftMoreCreateSubtitle;

  /// Collapsed More subtitle on the template Header
  ///
  /// In en, this message translates to:
  /// **'Related posts'**
  String get postDraftMoreTemplateSubtitle;

  /// Label for an already linked parent on the create-draft Header
  ///
  /// In en, this message translates to:
  /// **'Parent post'**
  String get postDraftParentLinked;

  /// Toggle that sends a broadcast when the new post is saved
  ///
  /// In en, this message translates to:
  /// **'Notify broadcast'**
  String get postDraftNotifyBroadcast;

  /// Shown when broadcast is on but no audience is selected
  ///
  /// In en, this message translates to:
  /// **'Choose a location audience below'**
  String get postDraftNotifyChooseAudience;

  /// Broadcast audience summary on the create draft
  ///
  /// In en, this message translates to:
  /// **'Will notify: {audience}'**
  String postDraftWillNotify(String audience);

  /// Helper under the location umbrella notify toggle
  ///
  /// In en, this message translates to:
  /// **'People opted into All {location} updates'**
  String postDraftAllLocationUpdates(String location);

  /// Toggle that notifies people assigned on the schedule when the post is saved
  ///
  /// In en, this message translates to:
  /// **'Notify scheduled members'**
  String get postDraftNotifyScheduled;

  /// About / Info card heading on a post or create draft
  ///
  /// In en, this message translates to:
  /// **'Post Content'**
  String get viewPostBodyContent;

  /// Personal home section that opens the member journal
  ///
  /// In en, this message translates to:
  /// **'Devotionals'**
  String get personalDevotionalsSectionTitle;

  /// Devotionals section title
  ///
  /// In en, this message translates to:
  /// **'Devotionals'**
  String get devotionalsTitle;

  /// Devotionals section tab: landing with today's chapter and status
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get devotionalsTabOverview;

  /// Devotionals section tab: the member writing page
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get devotionalsTabJournal;

  /// Load while Overview reads today's chapter and status
  ///
  /// In en, this message translates to:
  /// **'Loading devotionals…'**
  String get devotionalsOverviewLoading;

  /// Guest Overview heading
  ///
  /// In en, this message translates to:
  /// **'Read one chapter a day'**
  String get devotionalsOverviewGuestTitle;

  /// Guest Overview teaching
  ///
  /// In en, this message translates to:
  /// **'The church reads one Bible chapter together each day. Sign in to keep a private journal for today\'s chapter.'**
  String get devotionalsOverviewGuestBody;

  /// Guest Overview button that asks the person to sign in
  ///
  /// In en, this message translates to:
  /// **'Sign in to write'**
  String get devotionalsOverviewSignIn;

  /// Overview card title for the member's own journal status
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get devotionalsOverviewTodayStatus;

  /// Overview button that opens the Journal tab
  ///
  /// In en, this message translates to:
  /// **'Open journal'**
  String get devotionalsOverviewOpenJournal;

  /// Overview link to the CTRIM teaching page
  ///
  /// In en, this message translates to:
  /// **'About daily devotionals'**
  String get devotionalsOverviewTeaching;

  /// Journal tab title when a guest opens Journal
  ///
  /// In en, this message translates to:
  /// **'Sign in to write'**
  String get devotionalsJournalSignInTitle;

  /// Journal tab body when a guest opens Journal
  ///
  /// In en, this message translates to:
  /// **'The journal is for signed-in members. Sign in or create an account to write today\'s notes.'**
  String get devotionalsJournalSignInBody;

  /// Personal hub subtitle for the journal
  ///
  /// In en, this message translates to:
  /// **'Today\'s chapter and your notes'**
  String get devotionalsHomeSubtitle;

  /// Full-page load while the journal opens
  ///
  /// In en, this message translates to:
  /// **'Loading your journal…'**
  String get devotionalsLoading;

  /// Empty state title before the member opts in
  ///
  /// In en, this message translates to:
  /// **'Keep a journal here'**
  String get devotionalsOptInTitle;

  /// Empty state body before the member opts in
  ///
  /// In en, this message translates to:
  /// **'The church reads one chapter a day. Start a journal to write notes for today\'s chapter. Your notes stay private.'**
  String get devotionalsOptInBody;

  /// Button that opts the member into the journal
  ///
  /// In en, this message translates to:
  /// **'Start my journal'**
  String get devotionalsOptInAction;

  /// Start gate when the member is not in a cell group
  ///
  /// In en, this message translates to:
  /// **'Join a cell group to begin'**
  String get devotionalsNeedGroupTitle;

  /// Start gate explanation
  ///
  /// In en, this message translates to:
  /// **'A signed-in member starts the journal from a cell group. A Leader, and a listed cell-group leader, can start without a group. After you begin, you can keep writing even if you later leave every group.'**
  String get devotionalsNeedGroupBody;

  /// Shown when an area admin has not set the first chapter
  ///
  /// In en, this message translates to:
  /// **'The reading plan has not started'**
  String get devotionalsPlanMissingTitle;

  /// Member copy when the plan is unset
  ///
  /// In en, this message translates to:
  /// **'An area admin sets the first book, chapter, and date. After that the chapter moves on each London day.'**
  String get devotionalsPlanMissingBody;

  /// Shown when the plan start date is still ahead
  ///
  /// In en, this message translates to:
  /// **'The reading plan starts on {date}.'**
  String devotionalsPlanStartsOn(String date);

  /// Shown when today's plan day document is missing
  ///
  /// In en, this message translates to:
  /// **'Today\'s chapter is not written yet.'**
  String get devotionalsChapterNotReady;

  /// Shown when a past plan day in the recent list is missing
  ///
  /// In en, this message translates to:
  /// **'This day\'s chapter is not written yet.'**
  String get devotionalsChapterNotReadyDay;

  /// Primary action that opens today's chapter on YouVersion
  ///
  /// In en, this message translates to:
  /// **'Read {chapter}'**
  String devotionalsReadChapter(String chapter);

  /// Fallback control that opens the same chapter on Bible Gateway
  ///
  /// In en, this message translates to:
  /// **'Bible Gateway'**
  String get devotionalsBibleGateway;

  /// Shown when both Bible links fail to open
  ///
  /// In en, this message translates to:
  /// **'Could not open that chapter.'**
  String get devotionalsReadFailed;

  /// Journal editor heading
  ///
  /// In en, this message translates to:
  /// **'Your notes'**
  String get devotionalsJournalTitle;

  /// Hint under the journal editor for adding a picture
  ///
  /// In en, this message translates to:
  /// **'You can insert an image using the insert image button in the toolbar.'**
  String get devotionalsImageHint;

  /// App bar action that exports the open journal day as a PDF
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get devotionalsSharePdfTooltip;

  /// Title of the private-journal PDF confirmation
  ///
  /// In en, this message translates to:
  /// **'Share these notes?'**
  String get devotionalsSharePdfConfirmTitle;

  /// Warns that a journal PDF leaves the app
  ///
  /// In en, this message translates to:
  /// **'This file holds your private notes. Sharing it takes those notes outside the app.'**
  String get devotionalsSharePdfConfirmBody;

  /// Confirms building and sharing the journal PDF
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get devotionalsSharePdfConfirmAction;

  /// App bar action that exports the recipient's submitted survey answers as a PDF
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get surveysSharePdfTooltip;

  /// Title of the private-survey PDF confirmation
  ///
  /// In en, this message translates to:
  /// **'Share these answers?'**
  String get surveysSharePdfConfirmTitle;

  /// Warns that a survey answers PDF leaves the app
  ///
  /// In en, this message translates to:
  /// **'This file holds your private answers. Sharing it takes those answers outside the app.'**
  String get surveysSharePdfConfirmBody;

  /// Confirms building and sharing the survey answers PDF
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get surveysSharePdfConfirmAction;

  /// Saves the journal without submitting
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get devotionalsSaveDraft;

  /// Save draft button while the journal draft is being written
  ///
  /// In en, this message translates to:
  /// **'Saving draft…'**
  String get devotionalsSavingDraft;

  /// Submit button while the journal is being locked
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get devotionalsSubmitting;

  /// Locks the journal for that day
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get devotionalsSubmit;

  /// Confirm before locking the journal
  ///
  /// In en, this message translates to:
  /// **'Submit this day?'**
  String get devotionalsSubmitConfirmTitle;

  /// Explains the submit lock
  ///
  /// In en, this message translates to:
  /// **'After you submit, you cannot edit this day\'s notes.'**
  String get devotionalsSubmitConfirmBody;

  /// Status chip after the member submits a day
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get devotionalsSubmitted;

  /// Status chip for an unsubmitted journal
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get devotionalsDraft;

  /// Status chip when that day has no journal yet
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get devotionalsNotStarted;

  /// List of recent London journal dates on the writing page
  ///
  /// In en, this message translates to:
  /// **'Recent days'**
  String get devotionalsRecentDays;

  /// Expands Recent days from the past three dates to the late-log week
  ///
  /// In en, this message translates to:
  /// **'Show more days'**
  String get devotionalsShowMoreDays;

  /// Collapses Recent days back to the past three dates
  ///
  /// In en, this message translates to:
  /// **'Show fewer days'**
  String get devotionalsShowFewerDays;

  /// Label for the current London date
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get devotionalsToday;

  /// Shown when a date path is older than the window
  ///
  /// In en, this message translates to:
  /// **'That day is outside the late-log week.'**
  String get devotionalsOutsideWindow;

  /// Snack after saving a draft
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get devotionalsDraftSaved;

  /// Snack after submitting a day
  ///
  /// In en, this message translates to:
  /// **'Journal submitted'**
  String get devotionalsSubmittedSnack;

  /// Area-admin page for the reading plan and submitted-days review
  ///
  /// In en, this message translates to:
  /// **'Manage devotionals'**
  String get devotionalsManageTitle;

  /// Personal hub subtitle for the area-admin devotionals page
  ///
  /// In en, this message translates to:
  /// **'Reading plan and who has submitted'**
  String get devotionalsManageSubtitle;

  /// Shown while the area-admin devotionals page loads the plan
  ///
  /// In en, this message translates to:
  /// **'Loading devotionals admin…'**
  String get devotionalsManageLoading;

  /// Shown when a non-admin opens the devotionals manage page
  ///
  /// In en, this message translates to:
  /// **'Only an area admin can manage devotionals.'**
  String get devotionalsManageDenied;

  /// Area-admin plan control title
  ///
  /// In en, this message translates to:
  /// **'Reading plan'**
  String get devotionalsPlanTitle;

  /// Area-admin action to choose the first chapter
  ///
  /// In en, this message translates to:
  /// **'Set the reading plan'**
  String get devotionalsSetPlan;

  /// Area-admin action to rebase today to the church chapter
  ///
  /// In en, this message translates to:
  /// **'Set today\'s chapter'**
  String get devotionalsRebasePlan;

  /// Area-admin action that runs the same writer as the daily job
  ///
  /// In en, this message translates to:
  /// **'Write today\'s chapter'**
  String get devotionalsWriteToday;

  /// Book picker label
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get devotionalsPlanBook;

  /// Chapter picker label
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get devotionalsPlanChapter;

  /// London start date for the reading plan
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get devotionalsPlanStartDate;

  /// Snack after setting or rebasing the plan
  ///
  /// In en, this message translates to:
  /// **'Reading plan saved'**
  String get devotionalsPlanSaved;

  /// Help on the set-start form
  ///
  /// In en, this message translates to:
  /// **'Choose the first chapter and the London date it begins. Each later day is the next chapter.'**
  String get devotionalsPlanHelpStart;

  /// Help on the rebase form
  ///
  /// In en, this message translates to:
  /// **'Today and later days follow this chapter. Past days keep the chapter already stored.'**
  String get devotionalsPlanHelpRebase;

  /// Shown when this profile cannot keep a journal
  ///
  /// In en, this message translates to:
  /// **'Journal unavailable'**
  String get devotionalsUnavailableTitle;

  /// Explains who cannot take part
  ///
  /// In en, this message translates to:
  /// **'Guests and placeholder profiles cannot keep a journal.'**
  String get devotionalsUnavailableBody;

  /// Personal and cell-group leader review title
  ///
  /// In en, this message translates to:
  /// **'Who has submitted'**
  String get devotionalsReviewTitle;

  /// Personal hub subtitle for the leader review list
  ///
  /// In en, this message translates to:
  /// **'Recent journal days for people you look after'**
  String get devotionalsReviewSubtitle;

  /// Opens the week grid of submitted and not submitted days
  ///
  /// In en, this message translates to:
  /// **'See who has submitted'**
  String get devotionalsReviewOpen;

  /// Opens one cell group's week grid
  ///
  /// In en, this message translates to:
  /// **'Open this group'**
  String get devotionalsReviewOpenGroup;

  /// Explains the week grid when the viewer cannot open notes
  ///
  /// In en, this message translates to:
  /// **'Submitted or not submitted, for today and the previous seven days. Notes stay private.'**
  String get devotionalsReviewHint;

  /// Explains the week grid when listed leaders or area admins can open notes
  ///
  /// In en, this message translates to:
  /// **'Tap a started day to read that person\'s notes.'**
  String get devotionalsReviewNotesHint;

  /// Empty leader review list or group grid
  ///
  /// In en, this message translates to:
  /// **'No one to show here yet.'**
  String get devotionalsReviewEmpty;

  /// Full-page load for the week grid
  ///
  /// In en, this message translates to:
  /// **'Loading journal days…'**
  String get devotionalsReviewLoading;

  /// Week grid header for the name column
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get devotionalsReviewPeople;

  /// Fallback when a journal person cannot be named
  ///
  /// In en, this message translates to:
  /// **'Unknown person'**
  String get devotionalsUnknownPerson;

  /// Prompt before a listed leader or area admin reads a journal
  ///
  /// In en, this message translates to:
  /// **'Open these notes?'**
  String get devotionalsOpenNotesTitle;

  /// Warns that the opened view is the whole Quill document
  ///
  /// In en, this message translates to:
  /// **'You will see the whole journal for this day, including Personal Application.'**
  String get devotionalsOpenNotesBody;

  /// Confirms opening another person's journal
  ///
  /// In en, this message translates to:
  /// **'Open notes'**
  String get devotionalsOpenNotesAction;

  /// App bar when reading another person's journal
  ///
  /// In en, this message translates to:
  /// **'{name}\'s notes'**
  String devotionalsNotesTitle(String name);

  /// Full-page load while another person's journal opens
  ///
  /// In en, this message translates to:
  /// **'Loading notes…'**
  String get devotionalsNotesLoading;

  /// Shown when a started day has no journal document
  ///
  /// In en, this message translates to:
  /// **'No notes for this day'**
  String get devotionalsNotesMissing;

  /// Explains a missing journal document
  ///
  /// In en, this message translates to:
  /// **'This person has not saved notes for that day.'**
  String get devotionalsNotesMissingBody;

  /// Shown when the viewer may see progress but not note text
  ///
  /// In en, this message translates to:
  /// **'You cannot open these notes'**
  String get devotionalsNotesDenied;

  /// Explains who may read journal text
  ///
  /// In en, this message translates to:
  /// **'Leaders see submitted or not submitted. Listed leaders of this person\'s current cell groups, and area admins, can open the notes.'**
  String get devotionalsNotesDeniedBody;

  /// Cell group Devotionals card for listed leaders and area admins
  ///
  /// In en, this message translates to:
  /// **'See who has submitted this week. You can open notes after a prompt.'**
  String get devotionalsGroupLeadersHint;

  /// Cell group Devotionals card for Leaders who cannot open notes
  ///
  /// In en, this message translates to:
  /// **'See who has submitted this week. Notes stay with listed leaders of this group.'**
  String get devotionalsGroupProgressHint;

  /// Title of the member's own devotionals reminder card
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get devotionalsReminderTitle;

  /// Subtitle when the devotionals reminder is off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get devotionalsReminderOff;

  /// Subtitle when the devotionals reminder is on
  ///
  /// In en, this message translates to:
  /// **'On at {time}'**
  String devotionalsReminderOn(String time);

  /// Explains the personal devotionals reminder
  ///
  /// In en, this message translates to:
  /// **'We\'ll remind you at this London time unless you\'ve already submitted today. The notice never includes your notes. Turn on notifications for this device in Settings if you want the reminder.'**
  String get devotionalsReminderHelp;

  /// Button that opens the devotionals reminder time picker
  ///
  /// In en, this message translates to:
  /// **'Remind me at {time}'**
  String devotionalsReminderTime(String time);

  /// Profile hint when the viewer may open this person's journal
  ///
  /// In en, this message translates to:
  /// **'Tap a started day to read the notes.'**
  String get userProfileDevotionalsOpenNotes;

  /// Template editor tab that previews the About write-up
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get templateEditorTabAbout;

  /// App bar save on the template editor
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get templateEditorSave;

  /// App bar action that opens the template edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get templateEditorEdit;

  /// Opens the template change-history page
  ///
  /// In en, this message translates to:
  /// **'Change history'**
  String get templateEditorHistory;

  /// Title of the short template edit sheet
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get templateEditSheetTitle;

  /// Subtitle of the short template edit sheet
  ///
  /// In en, this message translates to:
  /// **'Update the write-up, schedule, and photos'**
  String get templateEditSheetSubtitle;

  /// About action subtitle on the template edit sheet
  ///
  /// In en, this message translates to:
  /// **'Update the template write-up'**
  String get templateEditAboutSubtitle;

  /// Collapsed Header section for template-only fields
  ///
  /// In en, this message translates to:
  /// **'Template setup'**
  String get templateSetupTitle;

  /// One-line helper under Template setup on the template Header
  ///
  /// In en, this message translates to:
  /// **'Category, broadcast, subtitles, and usual days'**
  String get templateSetupSubtitle;

  /// Template setup label for Services or Cell Groups
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get templateSetupCategory;

  /// One-line helper under Category on template setup
  ///
  /// In en, this message translates to:
  /// **'Groups this template under Services or Cell Groups.'**
  String get templateSetupCategoryHelper;

  /// Template setup label for the default broadcast toggle
  ///
  /// In en, this message translates to:
  /// **'Default broadcast audience'**
  String get templateSetupBroadcast;

  /// One-line helper under default broadcast on template setup
  ///
  /// In en, this message translates to:
  /// **'Pre-fills who receives a broadcast on new posts.'**
  String get templateSetupBroadcastHelper;

  /// Shown when the template defaults to the location umbrella audience
  ///
  /// In en, this message translates to:
  /// **'New posts default to notifying {audience}'**
  String templateSetupBroadcastOn(String audience);

  /// Shown when the template does not pre-fill a broadcast audience
  ///
  /// In en, this message translates to:
  /// **'Organisers choose the audience when publishing'**
  String get templateSetupBroadcastOff;

  /// Template setup label for the subtitle pool
  ///
  /// In en, this message translates to:
  /// **'Template subtitles'**
  String get templateSetupSubtitles;

  /// One-line helper under the template subtitle list
  ///
  /// In en, this message translates to:
  /// **'Choices offered when creating a post from this template.'**
  String get templateSetupSubtitlesHelper;

  /// Empty state for the template subtitle list
  ///
  /// In en, this message translates to:
  /// **'No subtitles added yet'**
  String get templateSetupSubtitlesEmpty;

  /// Adds a subtitle to the template pool
  ///
  /// In en, this message translates to:
  /// **'Add subtitle'**
  String get templateSetupAddSubtitle;

  /// Template setup label for usual weekdays
  ///
  /// In en, this message translates to:
  /// **'Default days of week'**
  String get templateSetupDays;

  /// One-line helper under default days of week
  ///
  /// In en, this message translates to:
  /// **'Usual days for this template. Bulk create uses these.'**
  String get templateSetupDaysHelper;

  /// How many templates sit inside a Cell Groups or Services section
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No templates} =1{1 template} other{{count} templates}}'**
  String templateCategoryCount(int count);

  /// One-line helper under the Services template section
  ///
  /// In en, this message translates to:
  /// **'Sunday services and similar programmes'**
  String get templateCategoryServicesHelper;

  /// One-line helper under the Cell Groups template section
  ///
  /// In en, this message translates to:
  /// **'Cell group meetings'**
  String get templateCategoryCellGroupsHelper;

  /// App bar title on the bulk create page
  ///
  /// In en, this message translates to:
  /// **'Bulk Create Posts'**
  String get bulkCreateTitle;

  /// Progress while bulk create writes posts
  ///
  /// In en, this message translates to:
  /// **'Creating {created} of {total} posts…'**
  String bulkCreateCreating(int created, int total);

  /// Progress while bulk create reloads the template
  ///
  /// In en, this message translates to:
  /// **'Refreshing template…'**
  String get bulkCreateRefreshing;

  /// Primary action that writes every previewed post
  ///
  /// In en, this message translates to:
  /// **'Create {count} Posts'**
  String bulkCreateFab(int count);

  /// Snack bar after a bulk create run finishes
  ///
  /// In en, this message translates to:
  /// **'{count} posts created successfully'**
  String bulkCreateSuccess(int count);

  /// Snack bar when a bulk create run fails
  ///
  /// In en, this message translates to:
  /// **'Error creating posts: {error}'**
  String bulkCreateError(String error);

  /// One-line helper on the bulk create template section when a cover pool exists
  ///
  /// In en, this message translates to:
  /// **'Covers come from this template’s pool.'**
  String get bulkCreateTemplateHelper;

  /// One-line helper on the bulk create template section when the cover pool is empty
  ///
  /// In en, this message translates to:
  /// **'No cover pool on this template.'**
  String get bulkCreateTemplateHelperNoCovers;

  /// Applies one schedule preset to every previewed date
  ///
  /// In en, this message translates to:
  /// **'Apply schedule to all'**
  String get bulkCreateApplyScheduleAll;

  /// Applies one expected-attendance preset to every previewed date
  ///
  /// In en, this message translates to:
  /// **'Apply expected to all'**
  String get bulkCreateApplyExpectedAll;

  /// Section title when bulk create starts from an existing post
  ///
  /// In en, this message translates to:
  /// **'Post relationship'**
  String get bulkCreateRelationTitle;

  /// One-line helper on the bulk create relationship section
  ///
  /// In en, this message translates to:
  /// **'New posts sit under this post, or beside it when it already has a parent.'**
  String get bulkCreateRelationHelper;

  /// Bulk create makes the new posts children of the source post
  ///
  /// In en, this message translates to:
  /// **'Children of this post'**
  String get bulkCreateRelationChild;

  /// Bulk create makes the new posts siblings of the source post
  ///
  /// In en, this message translates to:
  /// **'Siblings of this post'**
  String get bulkCreateRelationSibling;

  /// Section title for the weekdays bulk create will use
  ///
  /// In en, this message translates to:
  /// **'Days of week'**
  String get bulkCreateDaysTitle;

  /// One-line helper when no weekday is selected
  ///
  /// In en, this message translates to:
  /// **'Choose one or more days.'**
  String get bulkCreateDaysHelperEmpty;

  /// One-line helper when at least one weekday is selected
  ///
  /// In en, this message translates to:
  /// **'A post on each selected day, every week.'**
  String get bulkCreateDaysHelper;

  /// Section title showing the selected week count and previewed posts
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =1{1 week} other{{weeks} weeks}} · {posts, plural, =1{1 post} other{{posts} posts}}'**
  String bulkCreateWeeksTitle(int weeks, int posts);

  /// One-line helper when the post cap shortens the week slider
  ///
  /// In en, this message translates to:
  /// **'Up to {maxPosts} posts at a time, so {maxWeeks} weeks at most with {dayCount} days.'**
  String bulkCreateWeeksHelper(int maxPosts, int maxWeeks, int dayCount);

  /// Slider label for the bulk create week count
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =1{1 week} other{{weeks} weeks}}'**
  String bulkCreateWeeksSlider(int weeks);

  /// Empty preview state when no weekday is selected
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day of the week to preview posts.'**
  String get bulkCreateChooseDays;

  /// Empty preview state when the selected days produce no dates
  ///
  /// In en, this message translates to:
  /// **'No upcoming dates found.'**
  String get bulkCreateNoDates;

  /// Preview action that picks another cover from the pool
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get bulkCreateCover;

  /// Preview action that picks another subtitle from the pool
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get bulkCreateSubtitle;

  /// Tooltip for shuffling a preview cover
  ///
  /// In en, this message translates to:
  /// **'Randomise cover'**
  String get bulkCreateRandomiseCover;

  /// Tooltip for shuffling a preview subtitle
  ///
  /// In en, this message translates to:
  /// **'Randomise subtitle'**
  String get bulkCreateRandomiseSubtitle;

  /// Preview label when no schedule preset is selected
  ///
  /// In en, this message translates to:
  /// **'No schedule'**
  String get bulkCreateNoSchedule;

  /// Fallback name for a missing schedule preset
  ///
  /// In en, this message translates to:
  /// **'Schedule preset'**
  String get bulkCreateSchedulePreset;

  /// Preview label when no expected-attendance preset is selected
  ///
  /// In en, this message translates to:
  /// **'No expected list'**
  String get bulkCreateNoExpected;

  /// Fallback name for a missing expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'Expected attendance'**
  String get bulkCreateExpectedAttendance;

  /// Title of the per-date schedule preset picker
  ///
  /// In en, this message translates to:
  /// **'Schedule preset'**
  String get bulkCreatePresetPickerTitle;

  /// Subtitle of the per-date schedule preset picker
  ///
  /// In en, this message translates to:
  /// **'Running order for this date'**
  String get bulkCreatePresetPickerSubtitle;

  /// Title of the per-date expected-attendance picker
  ///
  /// In en, this message translates to:
  /// **'Expected attendance preset'**
  String get bulkCreateExpectedPickerTitle;

  /// Subtitle of the per-date expected-attendance picker
  ///
  /// In en, this message translates to:
  /// **'Expected members for this date'**
  String get bulkCreateExpectedPickerSubtitle;

  /// Title of the apply-schedule-to-all picker
  ///
  /// In en, this message translates to:
  /// **'Apply to all'**
  String get bulkCreateApplyScheduleTitle;

  /// Subtitle of the apply-schedule-to-all picker
  ///
  /// In en, this message translates to:
  /// **'Use this running order on every date'**
  String get bulkCreateApplyScheduleSubtitle;

  /// Title of the apply-expected-to-all picker
  ///
  /// In en, this message translates to:
  /// **'Apply to all'**
  String get bulkCreateApplyExpectedTitle;

  /// Subtitle of the apply-expected-to-all picker
  ///
  /// In en, this message translates to:
  /// **'Use this expected-member list on every date'**
  String get bulkCreateApplyExpectedSubtitle;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMonday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTuesday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWednesday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThursday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFriday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySaturday;

  /// Weekday chip label
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySunday;

  /// Short Monday chip label
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// Short Tuesday chip label
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// Short Wednesday chip label
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// Short Thursday chip label
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// Short Friday chip label
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// Short Saturday chip label
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// Short Sunday chip label
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// One selected weekday, for example Every Tuesday
  ///
  /// In en, this message translates to:
  /// **'Every {day}'**
  String everyWeekday(String day);

  /// Joins the last weekday onto the earlier list
  ///
  /// In en, this message translates to:
  /// **'{leading} & {last}'**
  String everyWeekdaysJoin(String leading, String last);

  /// Shown when all seven weekdays are selected
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// Fallback when a linked parent post is not in the session list
  ///
  /// In en, this message translates to:
  /// **'Parent post'**
  String get postDraftParentMissing;

  /// Title of the create-draft save review
  ///
  /// In en, this message translates to:
  /// **'Ready to save?'**
  String get postSaveReviewTitle;

  /// Save review section for optional gaps
  ///
  /// In en, this message translates to:
  /// **'Still optional'**
  String get postSaveReviewOptionalSection;

  /// Save review section for notify choices
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get postSaveReviewNotificationsSection;

  /// Collapsed ready-items heading on the save review
  ///
  /// In en, this message translates to:
  /// **'LOOKING GOOD · {count}'**
  String postSaveReviewLookingGood(int count);

  /// Cancel save from the review sheet
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get postSaveReviewGoBack;

  /// Confirm save from the review sheet
  ///
  /// In en, this message translates to:
  /// **'Save post'**
  String get postSaveReviewSave;

  /// Save review subtitle when nothing optional is missing
  ///
  /// In en, this message translates to:
  /// **'All common fields look good — review and save when ready'**
  String get postSaveReviewAllGood;

  /// Save review subtitle counting optional gaps
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 optional item not set} other{{count} optional items not set}}'**
  String postSaveReviewOptionalCount(int count);

  /// Save review row for the post title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get postSaveReviewTitleRow;

  /// Save review row for the post subtitle
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get postSaveReviewSubtitleRow;

  /// Save review row for the post location
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get postSaveReviewLocation;

  /// Save review row for the event date
  ///
  /// In en, this message translates to:
  /// **'Event date'**
  String get postSaveReviewEventDate;

  /// Save review when the draft has no date
  ///
  /// In en, this message translates to:
  /// **'No date set — tap to choose date and time'**
  String get postSaveReviewNoDate;

  /// Save review date line for an all-day draft
  ///
  /// In en, this message translates to:
  /// **'{when} (all day)'**
  String postSaveReviewAllDayWhen(String when);

  /// Save review row for schedule roles
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get postSaveReviewSchedule;

  /// Save review when the draft has no schedule roles
  ///
  /// In en, this message translates to:
  /// **'No schedule roles yet'**
  String get postSaveReviewNoRoles;

  /// Save review when roles exist but nobody is assigned
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 role, none assigned yet} other{{count} roles, none assigned yet}}'**
  String postSaveReviewRolesUnassigned(int count);

  /// Save review when some schedule roles have people
  ///
  /// In en, this message translates to:
  /// **'{roles, plural, =1{1 role} other{{roles} roles}}, {assigned} assigned'**
  String postSaveReviewRolesAssigned(int roles, int assigned);

  /// Save review row for the cover image
  ///
  /// In en, this message translates to:
  /// **'Cover image'**
  String get postSaveReviewCover;

  /// Save review when the draft has no cover
  ///
  /// In en, this message translates to:
  /// **'No key graphic set'**
  String get postSaveReviewNoCover;

  /// Save review when the draft has a cover
  ///
  /// In en, this message translates to:
  /// **'Key graphic set'**
  String get postSaveReviewCoverSet;

  /// Save review row when more than one speaker is set, or none
  ///
  /// In en, this message translates to:
  /// **'Speakers'**
  String get postSaveReviewSpeakers;

  /// Save review row when one speaker is set
  ///
  /// In en, this message translates to:
  /// **'Lead speaker'**
  String get postSaveReviewLeadSpeaker;

  /// Save review when speakers are missing
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get postSaveReviewNotSet;

  /// Save review when a speaker is set without a name
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get postSaveReviewSet;

  /// Save review row for post tags
  ///
  /// In en, this message translates to:
  /// **'Post tags'**
  String get postSaveReviewPostTags;

  /// Save review when tags or attended people are empty
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get postSaveReviewNoneSelected;

  /// Save review count of selected post tags
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String postSaveReviewCountSelected(int count);

  /// Save review row for linked cell groups
  ///
  /// In en, this message translates to:
  /// **'Cell groups'**
  String get postSaveReviewCellGroups;

  /// Save review when no cell group is linked
  ///
  /// In en, this message translates to:
  /// **'None linked'**
  String get postSaveReviewNoneLinked;

  /// Save review count of linked cell groups
  ///
  /// In en, this message translates to:
  /// **'{count} linked'**
  String postSaveReviewCountLinked(int count);

  /// Save review row for a past-dated draft
  ///
  /// In en, this message translates to:
  /// **'Who attended'**
  String get postSaveReviewWhoAttended;

  /// Save review count of people marked attended
  ///
  /// In en, this message translates to:
  /// **'{count} attended'**
  String postSaveReviewAttendedCount(int count);

  /// Save review row for expected attendees
  ///
  /// In en, this message translates to:
  /// **'Expected attendees'**
  String get postSaveReviewExpected;

  /// Save review when no expected attendees are set
  ///
  /// In en, this message translates to:
  /// **'None set'**
  String get postSaveReviewNoneSet;

  /// Save review count of expected attendees
  ///
  /// In en, this message translates to:
  /// **'{count} expected'**
  String postSaveReviewExpectedCount(int count);

  /// Save review row for contributors
  ///
  /// In en, this message translates to:
  /// **'Contributors'**
  String get postSaveReviewContributors;

  /// Save review when no extra contributors are listed
  ///
  /// In en, this message translates to:
  /// **'Only you can edit this post'**
  String get postSaveReviewOnlyYou;

  /// Save review count of contributors
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 contributor} other{{count} contributors}}'**
  String postSaveReviewContributorCount(int count);

  /// Save review row for the media gallery
  ///
  /// In en, this message translates to:
  /// **'Media gallery'**
  String get postSaveReviewMedia;

  /// Save review when the gallery is empty
  ///
  /// In en, this message translates to:
  /// **'No photos or videos'**
  String get postSaveReviewNoMedia;

  /// Save review count of gallery items
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String postSaveReviewMediaCount(int count);

  /// Save review row for broadcast notify
  ///
  /// In en, this message translates to:
  /// **'Broadcast notify'**
  String get postSaveReviewBroadcast;

  /// Save review when broadcast notify is off
  ///
  /// In en, this message translates to:
  /// **'Off — no push on save'**
  String get postSaveReviewBroadcastOff;

  /// Save review when broadcast is on without an audience
  ///
  /// In en, this message translates to:
  /// **'On, but no audience — add notifiable tags'**
  String get postSaveReviewBroadcastNoAudience;

  /// Save review when broadcast will send
  ///
  /// In en, this message translates to:
  /// **'Will notify: {audience}'**
  String postSaveReviewWillNotify(String audience);

  /// Save review row for scheduled-member notify
  ///
  /// In en, this message translates to:
  /// **'Scheduled notify'**
  String get postSaveReviewScheduled;

  /// Save review when scheduled notify is off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get postSaveReviewOff;

  /// Save review when scheduled notify is on with nobody assigned
  ///
  /// In en, this message translates to:
  /// **'On, but no one is assigned on the schedule'**
  String get postSaveReviewScheduledNoAssignees;

  /// Save review when scheduled notify will send
  ///
  /// In en, this message translates to:
  /// **'Will notify people assigned to schedule roles'**
  String get postSaveReviewScheduledWillNotify;

  /// Schedule preset subtitle when no start time is stored
  ///
  /// In en, this message translates to:
  /// **'No typical start'**
  String get schedulePresetNoTypicalStart;

  /// How many roles a schedule preset has
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 role} other{{count} roles}}'**
  String schedulePresetRoleCount(int count);

  /// How many people are assigned on a schedule preset
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String schedulePresetPeopleCount(int count);

  /// Default title of the schedule preset picker
  ///
  /// In en, this message translates to:
  /// **'Schedule preset'**
  String get schedulePresetPickerTitle;

  /// Default subtitle of the schedule preset picker
  ///
  /// In en, this message translates to:
  /// **'Choose which running order to apply'**
  String get schedulePresetPickerSubtitle;

  /// Wizard subtitle when creating a post
  ///
  /// In en, this message translates to:
  /// **'Choose the running order for this post'**
  String get schedulePresetPickerCreateSubtitle;

  /// Template editor subtitle when switching schedule presets
  ///
  /// In en, this message translates to:
  /// **'Edit a different running order on this template'**
  String get schedulePresetPickerEditSubtitle;

  /// Expected-attendance preset subtitle when the list is empty
  ///
  /// In en, this message translates to:
  /// **'No expected people'**
  String get expectedPresetNoPeople;

  /// How many people an expected-attendance preset has
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expected} other{{count} expected}}'**
  String expectedPresetPeopleCount(int count);

  /// Default title of the expected-attendance preset picker
  ///
  /// In en, this message translates to:
  /// **'Expected attendance preset'**
  String get expectedPresetPickerTitle;

  /// Default subtitle of the expected-attendance preset picker
  ///
  /// In en, this message translates to:
  /// **'Choose which expected-member list to apply'**
  String get expectedPresetPickerSubtitle;

  /// Wizard subtitle when creating a post
  ///
  /// In en, this message translates to:
  /// **'Choose the expected-member list for this post'**
  String get expectedPresetPickerCreateSubtitle;

  /// Template editor subtitle when switching expected presets
  ///
  /// In en, this message translates to:
  /// **'Edit a different expected-member list on this template'**
  String get expectedPresetPickerEditSubtitle;

  /// Services template category label
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get templateCategoryServices;

  /// Cell Groups template category label
  ///
  /// In en, this message translates to:
  /// **'Cell Groups'**
  String get templateCategoryCellGroups;

  /// App bar title on the create-post template picker
  ///
  /// In en, this message translates to:
  /// **'Choose Template'**
  String get templatePickerTitle;

  /// Search hint on the template picker
  ///
  /// In en, this message translates to:
  /// **'Search templates...'**
  String get templatePickerSearch;

  /// Location chip that shows every template
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get templatePickerAllLocations;

  /// Access denied on the create-post template picker
  ///
  /// In en, this message translates to:
  /// **'Only leaders can create posts from templates.'**
  String get templatePickerDenied;

  /// Load error title on template lists
  ///
  /// In en, this message translates to:
  /// **'Could not load templates'**
  String get templatePickerLoadError;

  /// Initial load status on template lists
  ///
  /// In en, this message translates to:
  /// **'Checking local cache…'**
  String get templatePickerCheckingCache;

  /// Empty state title on the template picker
  ///
  /// In en, this message translates to:
  /// **'No templates found'**
  String get templatePickerEmptyTitle;

  /// Empty state body when search or filters hide every template
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search or filters'**
  String get templatePickerEmptySearch;

  /// Empty state body when the picker has no templates
  ///
  /// In en, this message translates to:
  /// **'No templates available at the moment'**
  String get templatePickerEmptyNone;

  /// Clears search and location filters on the template picker
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get templatePickerClearFilters;

  /// Empty Cell Groups or Services section on the picker
  ///
  /// In en, this message translates to:
  /// **'No {category} templates.'**
  String templatePickerNoCategory(String category);

  /// Badge on the blank template tile
  ///
  /// In en, this message translates to:
  /// **'BLANK'**
  String get templatePickerBlankBadge;

  /// Title of the in-memory blank create template
  ///
  /// In en, this message translates to:
  /// **'Blank Template'**
  String get templatePickerBlankTitle;

  /// Description of the in-memory blank create template
  ///
  /// In en, this message translates to:
  /// **'A clean slate. Edit to your heart\'s content!'**
  String get templatePickerBlankDescription;

  /// Tile action that opens bulk create for a template
  ///
  /// In en, this message translates to:
  /// **'Bulk Create'**
  String get templatePickerBulkCreate;

  /// Tile action that starts a post from the blank template
  ///
  /// In en, this message translates to:
  /// **'Start from Blank'**
  String get templatePickerStartBlank;

  /// Tile action that starts a post from a template
  ///
  /// In en, this message translates to:
  /// **'Use Template'**
  String get templatePickerUse;

  /// All-day chip on a template tile
  ///
  /// In en, this message translates to:
  /// **'All Day'**
  String get templatePickerAllDay;

  /// Online chip on a template tile
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get templatePickerOnline;

  /// Chip when a template has more than one schedule preset
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 schedule preset} other{{count} schedule presets}}'**
  String templatePickerSchedulePresetCount(int count);

  /// Chip when a template has more than one expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expected preset} other{{count} expected presets}}'**
  String templatePickerExpectedPresetCount(int count);

  /// App bar title on the manage templates page
  ///
  /// In en, this message translates to:
  /// **'Post Templates'**
  String get templatesPageTitle;

  /// FAB and dialog title for creating a template
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get templatesNew;

  /// Access denied on the manage templates page
  ///
  /// In en, this message translates to:
  /// **'Only leaders can manage post templates.'**
  String get templatesDenied;

  /// Empty state title on the manage templates page
  ///
  /// In en, this message translates to:
  /// **'No templates yet'**
  String get templatesEmptyTitle;

  /// Empty state body on the manage templates page
  ///
  /// In en, this message translates to:
  /// **'Create a new template to get started.'**
  String get templatesEmptyBody;

  /// Empty Cell Groups or Services section on the manage page
  ///
  /// In en, this message translates to:
  /// **'No {category} templates yet.'**
  String templatesNoCategoryYet(String category);

  /// Adds a template in the open category
  ///
  /// In en, this message translates to:
  /// **'Add {category} template'**
  String templatesAddCategory(String category);

  /// Overflow menu tooltip on a manage-template tile
  ///
  /// In en, this message translates to:
  /// **'Template actions'**
  String get templatesActions;

  /// Opens the template editor from the manage list
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get templatesEdit;

  /// Duplicates a template from the manage list
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get templatesDuplicate;

  /// Progress title while a new template is created
  ///
  /// In en, this message translates to:
  /// **'Creating template'**
  String get templatesCreatingTitle;

  /// Progress message while a new template is created
  ///
  /// In en, this message translates to:
  /// **'Creating template…'**
  String get templatesCreatingMessage;

  /// Error title when creating a template fails
  ///
  /// In en, this message translates to:
  /// **'Could not create template'**
  String get templatesCreateFailed;

  /// Progress message while a template is written locally
  ///
  /// In en, this message translates to:
  /// **'Saving local copy…'**
  String get templatesSavingLocal;

  /// Confirm dialog title for duplicating a template
  ///
  /// In en, this message translates to:
  /// **'Duplicate template'**
  String get templatesDuplicateTitle;

  /// Confirm dialog body for duplicating a template
  ///
  /// In en, this message translates to:
  /// **'Create a copy of \"{title}\"?'**
  String templatesDuplicateBody(String title);

  /// Progress title while a template is duplicated
  ///
  /// In en, this message translates to:
  /// **'Duplicating template'**
  String get templatesDuplicatingTitle;

  /// Progress message while a template is duplicated
  ///
  /// In en, this message translates to:
  /// **'Duplicating template…'**
  String get templatesDuplicatingMessage;

  /// Error title when duplicating a template fails
  ///
  /// In en, this message translates to:
  /// **'Could not duplicate template'**
  String get templatesDuplicateFailed;

  /// Title given to a duplicated template or preset
  ///
  /// In en, this message translates to:
  /// **'Copy of {title}'**
  String templatesCopyOf(String title);

  /// Title field on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get templatesTitleLabel;

  /// Title hint on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunday Service'**
  String get templatesTitleHint;

  /// Validation when the new-template title is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get templatesTitleRequired;

  /// Description field on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get templatesDescriptionLabel;

  /// Description hint on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'What this template is for'**
  String get templatesDescriptionHint;

  /// Category field on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get templatesCategoryLabel;

  /// Confirm button on the new-template dialog
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get templatesCreateAction;

  /// Stored description when a new template is created without one
  ///
  /// In en, this message translates to:
  /// **'New post template'**
  String get templatesDefaultDescription;

  /// Access denied on the template editor
  ///
  /// In en, this message translates to:
  /// **'Only leaders can edit post templates.'**
  String get templateEditorDenied;

  /// Delete action on template subtitle and preset menus
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get templateEditorDelete;

  /// Rename action on a template preset menu
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get templateEditorRename;

  /// Tooltip that copies the current schedule preset
  ///
  /// In en, this message translates to:
  /// **'Duplicate schedule preset'**
  String get templatePresetDuplicate;

  /// Overflow menu tooltip on the schedule preset bar
  ///
  /// In en, this message translates to:
  /// **'Schedule preset actions'**
  String get templatePresetActions;

  /// Adds a new empty schedule or expected preset
  ///
  /// In en, this message translates to:
  /// **'Add empty preset'**
  String get templatePresetAddEmpty;

  /// Opens the picker to edit a different preset
  ///
  /// In en, this message translates to:
  /// **'Switch preset'**
  String get templatePresetSwitch;

  /// Default name for a newly added schedule preset
  ///
  /// In en, this message translates to:
  /// **'Schedule {number}'**
  String templatePresetDefaultName(int number);

  /// Dialog title for renaming a schedule preset
  ///
  /// In en, this message translates to:
  /// **'Rename schedule preset'**
  String get templatePresetRenameTitle;

  /// Confirm dialog title for deleting a schedule preset
  ///
  /// In en, this message translates to:
  /// **'Delete schedule preset?'**
  String get templatePresetDeleteTitle;

  /// Confirm dialog body for deleting a schedule preset
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed from this template. This does not change existing posts.'**
  String templatePresetDeleteBody(String name);

  /// Tooltip that copies the current expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'Duplicate expected preset'**
  String get templateExpectedDuplicate;

  /// Overflow menu tooltip on the expected-attendance preset bar
  ///
  /// In en, this message translates to:
  /// **'Expected attendance preset actions'**
  String get templateExpectedActions;

  /// Default name for a newly added expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'Expected {number}'**
  String templateExpectedDefaultName(int number);

  /// Dialog title for renaming an expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'Rename expected preset'**
  String get templateExpectedRenameTitle;

  /// Confirm dialog title for deleting an expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'Delete expected attendance preset?'**
  String get templateExpectedDeleteTitle;

  /// Confirm dialog body for deleting an expected-attendance preset
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed from this template. This does not change existing posts.'**
  String templateExpectedDeleteBody(String name);

  /// Name field on the preset rename dialog
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get templatePresetNameLabel;

  /// Name hint on the preset rename dialog
  ///
  /// In en, this message translates to:
  /// **'e.g. Team A'**
  String get templatePresetNameHint;

  /// Validation when a preset name is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get templatePresetNameRequired;

  /// Dialog title for adding a template subtitle
  ///
  /// In en, this message translates to:
  /// **'Add Subtitle'**
  String get templateSubtitleAddTitle;

  /// Dialog title for editing a template subtitle
  ///
  /// In en, this message translates to:
  /// **'Edit Subtitle'**
  String get templateSubtitleEditTitle;

  /// Confirm dialog title for deleting a template subtitle
  ///
  /// In en, this message translates to:
  /// **'Delete Subtitle'**
  String get templateSubtitleDeleteTitle;

  /// Field label on the template subtitle dialog
  ///
  /// In en, this message translates to:
  /// **'Subtitle text'**
  String get templateSubtitleFieldLabel;

  /// Field hint on the template subtitle dialog
  ///
  /// In en, this message translates to:
  /// **'Enter subtitle text...'**
  String get templateSubtitleFieldHint;

  /// Confirm button that adds a template subtitle
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get templateSubtitleAddAction;

  /// Confirm dialog body for deleting a template subtitle
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{subtitle}\"?'**
  String templateSubtitleDeleteBody(String subtitle);

  /// Heading for the template cover pool on Media
  ///
  /// In en, this message translates to:
  /// **'Cover Image Pool'**
  String get templateCoverPoolTitle;

  /// Helper under the template cover pool heading
  ///
  /// In en, this message translates to:
  /// **'Add cover images that are randomly or manually picked as the post key graphic when creating posts (including bulk create). URLs are tested first; Google Drive share links are converted automatically.'**
  String get templateCoverPoolHelper;

  /// Empty state for the template cover pool
  ///
  /// In en, this message translates to:
  /// **'No cover images added yet'**
  String get templateCoverPoolEmpty;

  /// Adds an image to the template cover pool
  ///
  /// In en, this message translates to:
  /// **'Add Cover Image'**
  String get templateCoverPoolAdd;

  /// Fallback title for a cover-pool video without a title
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get templateCoverPoolVideo;

  /// Fallback title for a cover-pool image without a title
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get templateCoverPoolImage;

  /// Removes an item from the template cover pool
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get templateCoverPoolRemove;

  /// Progress title while a template is saved
  ///
  /// In en, this message translates to:
  /// **'Saving template'**
  String get templateSavingTitle;

  /// Progress message while a template save is prepared
  ///
  /// In en, this message translates to:
  /// **'Preparing template…'**
  String get templateSavingPreparing;

  /// Error title when saving a template fails
  ///
  /// In en, this message translates to:
  /// **'Could not save template'**
  String get templateSaveFailed;

  /// Progress message while a template is written remotely
  ///
  /// In en, this message translates to:
  /// **'Saving to cloud…'**
  String get templateSavingCloud;

  /// Progress message while a saved template is cached
  ///
  /// In en, this message translates to:
  /// **'Updating local copy…'**
  String get templateSavingLocal;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
