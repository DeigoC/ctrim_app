import 'package:ctrim_app/utility/personal_hub_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PersonalHubLayout.sections', () {
    test('signed-in order puts shortcuts above schedules', () {
      expect(
        PersonalHubLayout.sections(guest: false, wide: false),
        [
          PersonalHubSection.profile,
          PersonalHubSection.surveys,
          PersonalHubSection.devotionals,
          PersonalHubSection.forYou,
          PersonalHubSection.peopleAndTeams,
          PersonalHubSection.schedules,
          PersonalHubSection.adminTools,
          PersonalHubSection.settings,
          PersonalHubSection.signOut,
        ],
      );
    });

    test('wide signed-in uses the same first layout', () {
      expect(
        PersonalHubLayout.sections(guest: false, wide: true),
        PersonalHubLayout.sections(guest: false, wide: false),
      );
    });

    test('guest layout has welcome, For You, People, Settings', () {
      expect(
        PersonalHubLayout.sections(guest: true, wide: false),
        [
          PersonalHubSection.profile,
          PersonalHubSection.forYou,
          PersonalHubSection.peopleAndTeams,
          PersonalHubSection.settings,
        ],
      );
    });

    test('guest layout omits surveys, schedules, and sign out', () {
      final sections = PersonalHubLayout.sections(guest: true, wide: true);
      expect(sections, isNot(contains(PersonalHubSection.surveys)));
      expect(sections, isNot(contains(PersonalHubSection.devotionals)));
      expect(sections, isNot(contains(PersonalHubSection.schedules)));
      expect(sections, isNot(contains(PersonalHubSection.signOut)));
      expect(sections, isNot(contains(PersonalHubSection.adminTools)));
    });
  });

  group('PersonalHubLayout.showSurveys', () {
    test('shows for an active signed-in profile', () {
      expect(
        PersonalHubLayout.showSurveys(
          guest: false,
          profileActive: true,
          placeholder: false,
        ),
        isTrue,
      );
    });

    test('hides for guests, inactive profiles, and placeholders', () {
      expect(
        PersonalHubLayout.showSurveys(
          guest: true,
          profileActive: true,
          placeholder: false,
        ),
        isFalse,
      );
      expect(
        PersonalHubLayout.showSurveys(
          guest: false,
          profileActive: false,
          placeholder: false,
        ),
        isFalse,
      );
      expect(
        PersonalHubLayout.showSurveys(
          guest: false,
          profileActive: true,
          placeholder: true,
        ),
        isFalse,
      );
    });
  });
}
