/// Named Personal hub blocks. [PersonalHome] paints them in this order.
///
/// Phone and wide may return different lists later. Reordering the hub is
/// changing these lists, not untangling one `build` method.
enum PersonalHubSection {
  profile,
  surveys,
  devotionals,
  forYou,
  peopleAndTeams,
  schedules,
  adminTools,
  settings,
  signOut,
}

class PersonalHubLayout {
  PersonalHubLayout._();

  /// First signed-in layout (iterable starting point, not a freeze).
  static const List<PersonalHubSection> signedInOrder = [
    PersonalHubSection.profile,
    PersonalHubSection.surveys,
    PersonalHubSection.devotionals,
    PersonalHubSection.forYou,
    PersonalHubSection.peopleAndTeams,
    PersonalHubSection.schedules,
    PersonalHubSection.adminTools,
    PersonalHubSection.settings,
    PersonalHubSection.signOut,
  ];

  /// First guest layout: welcome, For You, People & Teams (View Ministries),
  /// Settings. No surveys or schedules.
  static const List<PersonalHubSection> guestOrder = [
    PersonalHubSection.profile,
    PersonalHubSection.forYou,
    PersonalHubSection.peopleAndTeams,
    PersonalHubSection.settings,
  ];

  /// Sections for the current viewer.
  ///
  /// [wide] is accepted so phone and wide can diverge later. The first
  /// layout is the same on both.
  static List<PersonalHubSection> sections({
    required bool guest,
    required bool wide,
  }) {
    return switch ((guest, wide)) {
      (true, _) => guestOrder,
      (false, _) => signedInOrder,
    };
  }

  /// Surveys inbox is for an active community profile that can sign in.
  static bool showSurveys({
    required bool guest,
    required bool profileActive,
    required bool placeholder,
  }) {
    return !guest && profileActive && !placeholder;
  }

  /// Journal entry matches Surveys: active signed-in profile, not a placeholder.
  static bool showDevotionals({
    required bool guest,
    required bool profileActive,
    required bool placeholder,
  }) {
    return showSurveys(
      guest: guest,
      profileActive: profileActive,
      placeholder: placeholder,
    );
  }
}
