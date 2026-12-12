import 'package:ctrim_app/utility/season_programme_wiring.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SeasonProgrammeWiring container template', () {
    test('uses the line override, then the tag, then nothing', () {
      expect(
        SeasonProgrammeWiring.resolveContainerTemplateId(
          lineOverride: ' line ',
          tagDefault: 'tag',
        ),
        'line',
      );
      expect(
        SeasonProgrammeWiring.resolveContainerTemplateId(
          lineOverride: '  ',
          tagDefault: ' tag ',
        ),
        'tag',
      );
      expect(
        SeasonProgrammeWiring.resolveContainerTemplateId(
          lineOverride: null,
          tagDefault: '',
        ),
        isNull,
      );
    });

    test('title prefers the template, then the tag name', () {
      expect(
        SeasonProgrammeWiring.containerTitle(
          tagName: 'Sunday',
          templateTitle: ' Morning worship ',
        ),
        'Morning worship',
      );
      expect(
        SeasonProgrammeWiring.containerTitle(
          tagName: ' Sunday ',
          templateTitle: ' ',
        ),
        'Sunday',
      );
      expect(
        SeasonProgrammeWiring.containerTitle(tagName: ' ', templateTitle: null),
        'Service',
      );
    });

    test('location prefers the container template, then the day template', () {
      expect(
        SeasonProgrammeWiring.containerLocation(
          containerLocation: ' Belfast ',
          dayLocation: 'Portadown',
          fallback: 'North Coast',
        ),
        'Belfast',
      );
      expect(
        SeasonProgrammeWiring.containerLocation(
          containerLocation: '',
          dayLocation: ' Portadown ',
          fallback: 'North Coast',
        ),
        'Portadown',
      );
      expect(
        SeasonProgrammeWiring.containerLocation(
          containerLocation: null,
          dayLocation: ' ',
          fallback: ' North Coast ',
        ),
        'North Coast',
      );
    });

    test('keeps the line tag first and drops blanks and duplicates', () {
      expect(
        SeasonProgrammeWiring.containerTagIds(
          templateTagIds: const ['tag-sun', ' ', 'tag-youth', 'tag-sun'],
          lineTagId: ' tag-sun ',
        ),
        ['tag-sun', 'tag-youth'],
      );
    });
  });

  group('SeasonProgrammeWiring attach', () {
    test('lists only an undated period parent', () {
      expect(
        SeasonProgrammeWiring.canListForAttach(
          isPeriodParent: true,
          hasEventDate: false,
        ),
        isTrue,
      );
      expect(
        SeasonProgrammeWiring.canListForAttach(
          isPeriodParent: true,
          hasEventDate: true,
        ),
        isFalse,
      );
      expect(
        SeasonProgrammeWiring.canListForAttach(
          isPeriodParent: false,
          hasEventDate: false,
        ),
        isFalse,
      );
    });

    test('accepts an undated period parent under the required parent', () {
      expect(
        SeasonProgrammeWiring.refusal(
          isPeriodParent: true,
          hasEventDate: false,
          parentId: ' year-1 ',
          requiredParentId: 'year-1',
        ),
        isNull,
      );
    });

    test('refuses a dated post before other problems', () {
      expect(
        SeasonProgrammeWiring.refusal(
          isPeriodParent: false,
          hasEventDate: true,
          parentId: 'year-1',
          requiredParentId: 'year-1',
        ),
        SeasonAttachRefusal.dated,
      );
    });

    test('refuses a post that is not a period parent', () {
      expect(
        SeasonProgrammeWiring.refusal(
          isPeriodParent: false,
          hasEventDate: false,
          parentId: 'year-1',
          requiredParentId: 'year-1',
        ),
        SeasonAttachRefusal.notPeriodParent,
      );
    });

    test('refuses a post filed under a different parent', () {
      expect(
        SeasonProgrammeWiring.refusal(
          isPeriodParent: true,
          hasEventDate: false,
          parentId: 'other-year',
          requiredParentId: 'year-1',
        ),
        SeasonAttachRefusal.wrongParent,
      );
      expect(
        SeasonProgrammeWiring.refusal(
          isPeriodParent: true,
          hasEventDate: false,
          parentId: null,
          requiredParentId: 'year-1',
        ),
        SeasonAttachRefusal.wrongParent,
      );
    });
  });

  group('SeasonProgrammeWiring title', () {
    test('follows the post when the title is empty or still automatic', () {
      expect(
        SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: '  ',
          postTitle: ' Spring ',
          previousAutoTitle: 'Winter',
        ),
        'Spring',
      );
      expect(
        SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: 'Winter',
          postTitle: 'Spring',
          previousAutoTitle: ' Winter ',
        ),
        'Spring',
      );
    });

    test('keeps a title the admin typed', () {
      expect(
        SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: ' Lent ',
          postTitle: 'Spring',
          previousAutoTitle: 'Winter',
        ),
        'Lent',
      );
      expect(
        SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: 'Lent',
          postTitle: 'Spring',
          previousAutoTitle: null,
        ),
        'Lent',
      );
    });
  });
}
