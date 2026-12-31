/// Hardcoded Drive `uc?id=` URLs for hub landing photo bands.
///
/// Same form as Information → About. A share `/file/d/…/view` page returns
/// HTML, so callers must store the download form. [CachedImageWidget] loads
/// through the web CORS proxy and the local byte cache.
abstract final class LandingPhotoUrls {
  /// Cell Groups Overview — living-room Bible study, 2160×1350.
  static const String cellGroupsOverview =
      'https://drive.google.com/uc?id=1eiXV5h62CZb3hrJf6fsWxxijVrPrj7nm';

  /// Personal hub greeting. People serving / handing food, 960×540.
  static const String personalHub =
      'https://drive.google.com/uc?id=1tRgTLNfI60d086RP6DqwzL17VC4FRkuA';

  /// `/personal/surveys` landing. Two people talking, clipboard. Crop left.
  static const String surveysLanding =
      'https://drive.google.com/uc?id=163dJCmTKT88_BPbfOIRIDG4LvqmR1D2c';

  /// `/personal/devotionals` landing. Open Bible and coffee. Crop centre.
  static const String devotionalsLanding =
      'https://drive.google.com/uc?id=1UjUJihE9gc7JnCcnTsls7_fs5ML6fofm';
}
