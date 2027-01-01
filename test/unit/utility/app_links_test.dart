import 'package:ctrim_app/utility/app_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLinks.postPath', () {
    test('encodes the id in /post/:id', () {
      expect(AppLinks.postPath('post-42'), '/post/post-42');
      expect(AppLinks.postPath('a b'), '/post/a%20b');
    });

    test('builds the edit path next to the view permalink', () {
      expect(AppLinks.postEditPath('post-42'), '/post/post-42/edit');
      expect(AppLinks.postEditPath('a b'), '/post/a%20b/edit');
      expect(
        AppLinks.postEditUrl('post-42'),
        'https://ctrim.org/post/post-42/edit',
      );
    });
  });

  group('AppLinks create-post paths', () {
    test('builds a template create path and optional seeds', () {
      expect(
        AppLinks.newPostPath(templateId: 'sunday'),
        '/posts/new?template=sunday',
      );
      expect(
        AppLinks.newPostPath(templateId: 'a b'),
        '/posts/new?template=a+b',
      );
      expect(
        AppLinks.newPostPath(
          templateId: 'sunday',
          cellGroupId: 'cg-1',
          parentId: 'parent-1',
        ),
        '/posts/new?template=sunday&cellGroup=cg-1&parent=parent-1',
      );
    });

    test('builds a cell-group meeting create path', () {
      expect(
        AppLinks.newCellGroupMeetingPath('cg-1'),
        '/cell-groups/cg-1/meetings/new',
      );
      expect(
        AppLinks.newCellGroupMeetingPath('a b'),
        '/cell-groups/a%20b/meetings/new',
      );
    });

    test('uses the public web origin for create links', () {
      expect(
        AppLinks.newPostUrl(templateId: 'sunday'),
        'https://ctrim.org/posts/new?template=sunday',
      );
      expect(
        AppLinks.newCellGroupMeetingUrl('cg-1'),
        'https://ctrim.org/cell-groups/cg-1/meetings/new',
      );
    });
  });

  group('AppLinks paths', () {
    test('builds shareable record paths', () {
      expect(AppLinks.cellGroupPath('cg-1'), '/cell-groups/cg-1');
      expect(AppLinks.churchPath('belfast'), '/churches/belfast');
      expect(
        AppLinks.churchPagePath('belfast', 'getting-here'),
        '/churches/belfast/pages/getting-here',
      );
      expect(
        AppLinks.churchPastorsPath('belfast'),
        '/churches/belfast/pastors',
      );
      expect(
        AppLinks.churchStatisticsPath('belfast'),
        '/churches/belfast/statistics',
      );
      expect(AppLinks.infoPath('core_values'), '/info/core_values');
      expect(AppLinks.testimonialPath('t-1'), '/testimonials/t-1');
      expect(AppLinks.personPath('u-1'), '/people/u-1');
      expect(AppLinks.ministriesPath, '/ministries');
      expect(AppLinks.ministryPath('worship'), '/ministries/worship');
      expect(
        AppLinks.ministryPath('worship', locationId: 'belfast'),
        '/ministries/worship?location=belfast',
      );
      expect(AppLinks.personalSchedulePath, '/personal/schedule');
      expect(
        AppLinks.personalMinistrySchedulePath,
        '/personal/ministry-schedule',
      );
      expect(AppLinks.personalPostsPath, '/personal/posts');
      expect(AppLinks.personalPeoplePath, '/personal/people');
      expect(AppLinks.personalNotificationsPath, '/personal/notifications');
      expect(AppLinks.personalPostTagsPath, '/personal/post-tags');
      expect(
          AppLinks.personalPostTagPath('youth'), '/personal/post-tags/youth');
      expect(AppLinks.personalSharePath, '/personal/share');
      expect(AppLinks.personalSettingsPath, '/personal/settings');
      expect(AppLinks.personalSurveysPath, '/personal/surveys');
      expect(AppLinks.devotionalsPath, '/devotionals');
      expect(AppLinks.devotionalsJournalPath, '/devotionals/journal');
      expect(
        AppLinks.devotionalsJournalDayPath('2026-12-27'),
        '/devotionals/journal/2026-12-27',
      );
      expect(AppLinks.personalDevotionalsPath, '/personal/devotionals');
      expect(AppLinks.personalSurveyPath('s-1'), '/personal/surveys/s-1');
      expect(AppLinks.personalSurveyPath('a b'), '/personal/surveys/a%20b');
      expect(
        AppLinks.personalSurveyPath('s-1', review: true),
        '/personal/surveys/s-1?review=1',
      );
    });

    test('uses the public web origin', () {
      expect(AppLinks.postUrl('post-42'), 'https://ctrim.org/post/post-42');
      expect(
        AppLinks.cellGroupUrl('cg-1'),
        'https://ctrim.org/cell-groups/cg-1',
      );
      expect(
          AppLinks.churchUrl('belfast'), 'https://ctrim.org/churches/belfast');
      expect(AppLinks.infoUrl('core_values'),
          'https://ctrim.org/info/core_values');
      expect(
        AppLinks.testimonialUrl('t-1'),
        'https://ctrim.org/testimonials/t-1',
      );
      expect(AppLinks.personUrl('u-1'), 'https://ctrim.org/people/u-1');
      expect(AppLinks.ministriesUrl(), 'https://ctrim.org/ministries');
      expect(
        AppLinks.ministryUrl('worship'),
        'https://ctrim.org/ministries/worship',
      );
    });
  });

  group('AppLinks.infoDocumentIdFromPayload', () {
    test('maps legacy JSON paths and passes through document ids', () {
      expect(
        AppLinks.infoDocumentIdFromPayload(
            'assets/info/ctrim_info/core_values.json'),
        'core_values',
      );
      expect(AppLinks.infoDocumentIdFromPayload('4xd'), '4xd');
    });
  });

  group('AppLinks.redirectFromUri', () {
    test('maps postId query to /post/:id', () {
      expect(
        AppLinks.redirectFromUri(
            Uri.parse('https://ctrim.org/?postId=post-42')),
        '/post/post-42',
      );
    });

    test('maps infoPage query to /info/:id', () {
      expect(
        AppLinks.redirectFromUri(
            Uri.parse('https://ctrim.org/?infoPage=core_values')),
        '/info/core_values',
      );
      expect(
        AppLinks.redirectFromUri(Uri.parse(
            'https://ctrim.org/?infoPage=assets/info/ctrim_info/4xd.json')),
        '/info/4xd',
      );
    });

    test('returns null when there is no known query', () {
      expect(
        AppLinks.redirectFromUri(Uri.parse('https://ctrim.org/bulletin')),
        isNull,
      );
    });

    test('prefers postId when both query params are present', () {
      expect(
        AppLinks.redirectFromUri(
          Uri.parse('https://ctrim.org/?postId=p1&infoPage=core_values'),
        ),
        '/post/p1',
      );
    });

    test('ignores empty postId', () {
      expect(
        AppLinks.redirectFromUri(Uri.parse('https://ctrim.org/?postId=')),
        isNull,
      );
    });

    test('encodes ids in the redirected path', () {
      expect(
        AppLinks.redirectFromUri(Uri.parse('https://ctrim.org/?postId=a b')),
        '/post/a%20b',
      );
    });
  });

  group('AppLinks home tabs', () {
    test('builds a path for each main section', () {
      expect(AppLinks.homeTabPath(AppLinks.bulletinTab), '/bulletin');
      expect(AppLinks.homeTabPath(AppLinks.ctrimTab), '/ctrim');
      expect(AppLinks.homeTabPath(AppLinks.cellGroupsTab), '/cell-groups');
      expect(AppLinks.homeTabPath(AppLinks.devotionalsTab), '/devotionals');
      expect(AppLinks.homeTabPath(AppLinks.personalTab), '/personal');
      expect(AppLinks.homeTabPath(AppLinks.donationsTab), '/donations');
    });

    test('clamps an unknown startup tab to CTRIM', () {
      expect(AppLinks.homeTabPath(99), '/ctrim');
      expect(AppLinks.clampHomeTab(-1), AppLinks.ctrimTab);
    });

    test('reads a section path and ignores record links', () {
      expect(AppLinks.homeTabIndexForPath('/personal'), AppLinks.personalTab);
      expect(
        AppLinks.homeTabIndexForPath('/devotionals'),
        AppLinks.devotionalsTab,
      );
      expect(
        AppLinks.homeTabIndexForPath('/devotionals/journal'),
        AppLinks.devotionalsTab,
      );
      expect(
        AppLinks.homeTabIndexForPath('/cell-groups'),
        AppLinks.cellGroupsTab,
      );
      expect(AppLinks.homeTabIndexForPath('/cell-groups/cg-1'), isNull);
      expect(AppLinks.homeTabIndexForPath('/post/post-42'), isNull);
      expect(AppLinks.homeTabIndexForPath('/post/post-42/edit'), isNull);
      expect(AppLinks.homeTabIndexForPath('/posts/new'), isNull);
      expect(
        AppLinks.homeTabIndexForPath('/cell-groups/cg-1/meetings/new'),
        isNull,
      );
      expect(AppLinks.homeTabIndexForPath('/'), isNull);
    });

    test('sends / to the startup tab and leaves a section link', () {
      expect(
        AppLinks.redirectLocation(
          Uri.parse('https://ctrim.org/'),
          preferredHomeTab: AppLinks.personalTab,
        ),
        '/personal',
      );
      expect(
        AppLinks.redirectLocation(
          Uri.parse('https://ctrim.org/bulletin'),
          preferredHomeTab: AppLinks.ctrimTab,
        ),
        isNull,
      );
    });

    test('redirects old Personal journal links to Journal', () {
      expect(
        AppLinks.redirectLocation(
          Uri.parse('https://ctrim.org/personal/devotionals'),
          preferredHomeTab: AppLinks.ctrimTab,
        ),
        '/devotionals/journal',
      );
      expect(
        AppLinks.redirectLocation(
          Uri.parse('https://ctrim.org/personal/devotionals/2026-12-27'),
          preferredHomeTab: AppLinks.ctrimTab,
        ),
        '/devotionals/journal/2026-12-27',
      );
    });

    test('still prefers a legacy post query over the startup tab', () {
      expect(
        AppLinks.redirectLocation(
          Uri.parse('https://ctrim.org/?postId=post-42'),
          preferredHomeTab: AppLinks.personalTab,
        ),
        '/post/post-42',
      );
    });

    test('steps a root permalink up to its section', () {
      expect(AppLinks.upPath('/post/post-42'), '/bulletin');
      expect(AppLinks.upPath('/post/post-42/edit'), '/post/post-42');
      expect(AppLinks.upPath('/post/a%20b/edit'), '/post/a%20b');
      expect(AppLinks.upPath('/posts/new'), '/bulletin');
      expect(AppLinks.upPath('/posts/new?template=sunday'), '/bulletin');
      expect(AppLinks.upPath('/cell-groups/cg-1'), '/cell-groups');
      expect(
        AppLinks.upPath('/cell-groups/cg-1/meetings/new'),
        '/cell-groups/cg-1',
      );
      expect(
        AppLinks.upPath('/cell-groups/a%20b/meetings/new'),
        '/cell-groups/a%20b',
      );
      expect(AppLinks.upPath('/churches/belfast'), '/ctrim');
      expect(AppLinks.upPath('/info/core_values'), '/ctrim');
      expect(AppLinks.upPath('/testimonials/t-1'), '/ctrim');
      expect(AppLinks.upPath('/people/u-1'), '/personal');
      expect(AppLinks.upPath('/ministries'), '/personal');
      expect(AppLinks.upPath('/donations'), '/donations');
      expect(AppLinks.upPath('/personal/schedule'), '/personal');
      expect(AppLinks.upPath('/personal/ministry-schedule'), '/personal');
      expect(AppLinks.upPath('/personal/posts'), '/personal');
      expect(AppLinks.upPath('/personal/people'), '/personal');
      expect(AppLinks.upPath('/personal/notifications'), '/personal');
      expect(AppLinks.upPath('/personal/post-tags'), '/personal');
      expect(AppLinks.upPath('/personal/share'), '/personal');
      expect(AppLinks.upPath('/personal/settings'), '/personal');
      expect(AppLinks.upPath('/personal/surveys'), '/personal');
      expect(AppLinks.upPath('/personal/surveys/s-1'), '/personal/surveys');
      expect(AppLinks.upPath('/devotionals'), '/devotionals');
      expect(AppLinks.upPath('/devotionals/journal'), '/devotionals');
      expect(
        AppLinks.upPath('/devotionals/journal/2026-12-27'),
        '/devotionals/journal',
      );
    });

    test('steps a nested ministry page up to View Ministries', () {
      expect(AppLinks.upPath('/ministries/worship'), '/ministries');
      expect(
        AppLinks.upPath('/ministries/worship?location=belfast'),
        '/ministries',
      );
    });

    test('steps a nested post-tag page up to Post Tags', () {
      expect(
        AppLinks.upPath('/personal/post-tags/youth'),
        '/personal/post-tags',
      );
    });

    test('steps a nested church page up to that church', () {
      expect(
        AppLinks.upPath('/churches/belfast/pages/getting-here'),
        '/churches/belfast',
      );
      expect(AppLinks.upPath('/churches/belfast/pastors'), '/churches/belfast');
      expect(
        AppLinks.upPath('/churches/belfast/statistics'),
        '/churches/belfast',
      );
      expect(
        AppLinks.upPath('/churches/north%20coast/pastors'),
        '/churches/north%20coast',
      );
    });

    test('sends an unknown section segment to the startup tab', () {
      expect(
        AppLinks.redirectHomeTabSegment(
          'personal',
          preferredHomeTab: AppLinks.bulletinTab,
        ),
        isNull,
      );
      expect(
        AppLinks.redirectHomeTabSegment(
          'nope',
          preferredHomeTab: AppLinks.cellGroupsTab,
        ),
        '/cell-groups',
      );
    });
  });
}
