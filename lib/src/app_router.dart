import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/event/event_head.dart';
import '../models/info/church_info.dart';
import '../models/info/church_page.dart';
import '../models/info/ctrim_info.dart';
import '../models/info/testimonial_info.dart';
import '../models/user.dart';
import '../models/user_tag.dart';
import '../pages/cell_groups/cell_group_detail_page.dart';
import '../pages/events/create_post_permalink_page.dart';
import '../pages/events/open_post_edit_page.dart';
import '../pages/events/open_post_page.dart';
import '../pages/home_page.dart';
import '../pages/information/church_info_page.dart';
import '../pages/information/church_location_stats_page.dart';
import '../pages/information/church_page_info_page.dart';
import '../pages/information/church_pastors_page.dart';
import '../pages/information/ctrim_info_page.dart';
import '../pages/information/testimonial_info_page.dart';
import '../pages/personal/manage_post_tags_page.dart';
import '../pages/personal/manage_user_tags_page.dart';
import '../pages/personal/my_surveys_page.dart';
import '../pages/personal/open_survey_page.dart';
import '../pages/personal/notification_management_page.dart';
import '../pages/personal/open_person_page.dart';
import '../pages/personal/personal_settings_page.dart';
import '../pages/personal/share_web_app_page.dart';
import '../pages/personal/view_all_users_page.dart';
import '../pages/personal/view_my_posts_page.dart';
import '../pages/personal/view_post_tag_page.dart';
import '../pages/personal/view_team_rota_page.dart';
import '../pages/personal/view_user_roles_page.dart';
import '../pages/personal/view_user_tag_page.dart';
import '../utility/app_context.dart';
import '../utility/app_links.dart';
import '../widgets/common/signed_in_permalink_gate.dart';
import 'localization/app_localizations.dart';

String _routeId(GoRouterState state, [String key = 'id']) {
  return Uri.decodeComponent(state.pathParameters[key] ?? '');
}

NoTransitionPage<void> _homeShellPage({
  required int tabIndex,
  int devotionalsSection = 0,
  String? journalDate,
}) {
  return NoTransitionPage<void>(
    key: AppLinks.homeShellPageKey,
    child: HomePage(
      tabIndex: tabIndex,
      devotionalsSection: devotionalsSection,
      journalDate: journalDate,
    ),
  );
}

GoRouter createAppRouter({int Function()? preferredHomeTab}) {
  int homeTab() =>
      AppLinks.clampHomeTab(preferredHomeTab?.call() ?? AppLinks.ctrimTab);

  // push/replace leave the address bar unchanged unless this is set.
  // Permalink opens use context.push, and those paths are real routes.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    initialLocation: '/',
    restorationScopeId: 'router',
    redirect: (context, state) => AppLinks.redirectLocation(
      state.uri,
      preferredHomeTab: homeTab(),
    ),
    routes: [
      GoRoute(
        // No builder: a page here would sit under the tab route and run a
        // second HomePage. `/` redirects to the startup tab before paint.
        path: '/',
        redirect: (context, state) {
          if (state.uri.path == '/' || state.uri.path.isEmpty) {
            return AppLinks.homeTabPath(homeTab());
          }
          return null;
        },
        routes: [
          GoRoute(
            path: 'post/:id/edit',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final head = extra is EventHead && extra.id == id ? extra : null;
              return OpenPostEditPage(postId: id, initialHead: head);
            },
          ),
          GoRoute(
            path: 'post/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final head = extra is EventHead && extra.id == id ? extra : null;
              return OpenPostPage(postId: id, initialHead: head);
            },
          ),
          GoRoute(
            // Sibling of `/post/:id` so `posts` is not treated as a shell tab.
            path: 'posts/new',
            builder: (context, state) {
              return CreatePostPermalinkPage.forTemplate(
                templateId: state.uri.queryParameters['template'],
                cellGroupId: state.uri.queryParameters['cellGroup'],
                parentId: state.uri.queryParameters['parent'],
              );
            },
          ),
          GoRoute(
            path: 'cell-groups/:id',
            builder: (context, state) =>
                CellGroupDetailPage(groupId: _routeId(state)),
          ),
          GoRoute(
            path: 'cell-groups/:id/meetings/new',
            builder: (context, state) => CreatePostPermalinkPage.forMeeting(
              groupId: _routeId(state),
            ),
          ),
          GoRoute(
            path: 'churches/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final church =
                  extra is ChurchInfo && extra.id == id ? extra : null;
              return ChurchInfoPage(documentId: id, initialChurch: church);
            },
            routes: [
              GoRoute(
                path: 'pages/:pageId',
                builder: (context, state) {
                  final churchId = _routeId(state);
                  final pageId = _routeId(state, 'pageId');
                  final extra = state.extra;
                  final page = extra is ChurchPage &&
                          extra.churchId == churchId &&
                          extra.id == pageId
                      ? extra
                      : null;
                  return ChurchPageInfoPage(
                    churchId: churchId,
                    documentId: pageId,
                    initialPage: page,
                  );
                },
              ),
              GoRoute(
                path: 'pastors',
                builder: (context, state) {
                  final id = _routeId(state);
                  final extra = state.extra;
                  final church =
                      extra is ChurchInfo && extra.id == id ? extra : null;
                  return ChurchPastorsPage(
                    documentId: id,
                    initialChurch: church,
                  );
                },
              ),
              GoRoute(
                path: 'statistics',
                builder: (context, state) {
                  final id = _routeId(state);
                  final extra = state.extra;
                  final church =
                      extra is ChurchInfo && extra.id == id ? extra : null;
                  return ChurchLocationStatsPage(
                    documentId: id,
                    initialChurch: church,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'info/:id',
            builder: (context, state) {
              final id = AppLinks.infoDocumentIdFromPayload(_routeId(state));
              final extra = state.extra;
              final info = extra is CtrimInfo && extra.id == id ? extra : null;
              return CTRIMInfoPage(documentId: id, initialInfo: info);
            },
          ),
          GoRoute(
            path: 'testimonials/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final testimonial =
                  extra is TestimonialInfo && extra.id == id ? extra : null;
              return TestimonialInfoPage(
                documentId: id,
                initialInfo: testimonial,
              );
            },
          ),
          GoRoute(
            path: 'people/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final user = extra is User && extra.id == id ? extra : null;
              return OpenPersonPage(userId: id, initialUser: user);
            },
          ),
          GoRoute(
            path: 'ministries',
            builder: (context, state) => const ManageUserTagsPage(),
          ),
          GoRoute(
            // Sibling of `/ministries` (not nested) so a push from church
            // stats or activity can pop straight back without the list under it.
            path: 'ministries/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final extra = state.extra;
              final args = extra is OpenMinistryArgs ? extra : null;
              final tag = args?.tag ??
                  (extra is UserTag && extra.id == id ? extra : null);
              final locationId =
                  state.uri.queryParameters['location'] ?? args?.locationId;
              return ViewUserTagPage(
                tagId: id,
                initialLocationId: locationId,
                onEdit: args?.onEdit,
                initialTag: tag,
              );
            },
          ),
          GoRoute(
            path: 'personal/schedule',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.mySchedule,
                builder: (context) => ViewUserRolesPage(
                  selectedUser: context.read<AppContext>().currentUser,
                ),
              );
            },
          ),
          GoRoute(
            path: 'personal/ministry-schedule',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.teamRota,
                builder: (_) => const ViewTeamRotaPage(),
              );
            },
          ),
          GoRoute(
            path: 'personal/posts',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.myPostsTitle,
                builder: (_) => const ViewMyPostsPage(),
              );
            },
          ),
          GoRoute(
            path: 'personal/people',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.volunteersMenuTitle,
                builder: (_) => const ViewAllUsersPage(),
              );
            },
          ),
          GoRoute(
            path: 'personal/notifications',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.personalNotificationsPageTitle,
                builder: (_) => const NotificationManagementPage(),
              );
            },
          ),
          GoRoute(
            path: 'personal/post-tags',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.managePostTagsTitle,
                builder: (_) => const ManagePostTagsPage(),
              );
            },
          ),
          GoRoute(
            // Sibling of `/personal/post-tags` so a push from elsewhere can
            // pop straight back without the catalogue under it.
            path: 'personal/post-tags/:id',
            builder: (context, state) {
              final id = _routeId(state);
              final l10n = AppLocalizations.of(context)!;
              final extra = state.extra;
              final onEdit = extra is OpenPostTagArgs ? extra.onEdit : null;
              return SignedInPermalinkGate(
                pageTitle: l10n.managePostTagsTitle,
                builder: (_) => ViewPostTagPage(
                  tagId: id,
                  onEdit: onEdit,
                ),
              );
            },
          ),
          GoRoute(
            path: 'personal/share',
            builder: (context, state) => const ShareWebAppPage(),
          ),
          GoRoute(
            path: 'personal/settings',
            builder: (context, state) => const PersonalSettingsPage(),
          ),
          GoRoute(
            path: 'personal/surveys',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.surveysTitle,
                builder: (_) => const MySurveysPage(),
              );
            },
          ),
          GoRoute(
            path: 'devotionals/journal/:date',
            pageBuilder: (context, state) => _homeShellPage(
              tabIndex: AppLinks.devotionalsTab,
              devotionalsSection: 1,
              journalDate: _routeId(state, 'date'),
            ),
          ),
          GoRoute(
            path: 'devotionals/journal',
            pageBuilder: (context, state) => _homeShellPage(
              tabIndex: AppLinks.devotionalsTab,
              devotionalsSection: 1,
            ),
          ),
          GoRoute(
            path: 'personal/devotionals',
            redirect: (context, state) => AppLinks.devotionalsJournalPath,
          ),
          GoRoute(
            path: 'personal/devotionals/:date',
            redirect: (context, state) => AppLinks.devotionalsJournalDayPath(
              _routeId(state, 'date'),
            ),
          ),
          GoRoute(
            path: 'personal/surveys/:id',
            builder: (context, state) {
              final l10n = AppLocalizations.of(context)!;
              return SignedInPermalinkGate(
                pageTitle: l10n.surveysTitle,
                builder: (_) => OpenSurveyPage(
                  surveyId: _routeId(state),
                  preferReview: state.uri.queryParameters['review'] == '1',
                ),
              );
            },
          ),
          // Last so record routes win. Home shell pages share one key so
          // Bulletin, CTRIM, Cell Groups, Devotionals, Personal, Donations,
          // and Journal permalinks keep HomePage state.
          GoRoute(
            path: ':homeTab',
            redirect: (context, state) => AppLinks.redirectHomeTabSegment(
              state.pathParameters['homeTab'] ?? '',
              preferredHomeTab: homeTab(),
            ),
            pageBuilder: (context, state) {
              final index = AppLinks.homeTabIndexForSegment(
                    state.pathParameters['homeTab'] ?? '',
                  ) ??
                  homeTab();
              return _homeShellPage(tabIndex: index);
            },
          ),
        ],
      ),
    ],
  );
}
