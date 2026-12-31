import 'package:ctrim_app/utility/landing_photo_urls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slice 1 URLs use the Drive download form', () {
    const urls = [
      LandingPhotoUrls.cellGroupsOverview,
      LandingPhotoUrls.personalSurveys,
      LandingPhotoUrls.personalDevotionals,
      LandingPhotoUrls.personalForYou,
      LandingPhotoUrls.personalPeopleAndTeams,
    ];

    for (final url in urls) {
      expect(url, startsWith('https://drive.google.com/uc?id='));
      expect(url, isNot(contains('/file/d/')));
      expect(url, isNot(contains('/view')));
    }

    expect(
      LandingPhotoUrls.cellGroupsOverview,
      contains('1eiXV5h62CZb3hrJf6fsWxxijVrPrj7nm'),
    );
    expect(
      LandingPhotoUrls.cellGroupsOverview,
      isNot(contains('1nG1r-fbzkxJxD6qa9jsvcubqCbye2DOS')),
    );
  });
}
