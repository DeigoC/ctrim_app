/// Hardcoded Drive `uc?id=` URLs for hub landing photo bands.
///
/// Same form as Information → About. A share `/file/d/…/view` page returns
/// HTML, so callers must store the download form. [CachedImageWidget] loads
/// through the web CORS proxy and the local byte cache.
abstract final class LandingPhotoUrls {
  /// Cell Groups Overview — living-room Bible study, 2160×1350.
  static const String cellGroupsOverview =
      'https://drive.google.com/uc?id=1eiXV5h62CZb3hrJf6fsWxxijVrPrj7nm';

  /// Personal → Surveys heading. Landscape office meeting.
  static const String personalSurveys =
      'https://drive.google.com/uc?id=1eIO6NjLkEaEV7NxY-STDhhxj1E8Jydqs';

  /// Personal → Devotionals heading. Open Bible outdoors.
  static const String personalDevotionals =
      'https://drive.google.com/uc?id=1rrEhO9KVZNlTNY8dZOQ9QGLX0wNmCnHa';

  /// Personal → For You heading. Notebook and coffee by a window.
  static const String personalForYou =
      'https://drive.google.com/uc?id=1K7hVPZUxvwxWlcJOGf1Xe3Hl-Dh2-mpM';

  /// Personal → People & Teams heading. People serving / handing food.
  static const String personalPeopleAndTeams =
      'https://drive.google.com/uc?id=1tRgTLNfI60d086RP6DqwzL17VC4FRkuA';
}
