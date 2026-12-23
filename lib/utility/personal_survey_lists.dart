import '../models/survey_request.dart';

/// Assigned, managed, and shared-review lists for the Personal Surveys page.
class PersonalSurveyLists {
  const PersonalSurveyLists({
    required this.assigned,
    required this.managed,
    required this.sharedReview,
  });

  final List<SurveyRequest> assigned;
  final List<SurveyRequest> managed;
  final List<SurveyRequest> sharedReview;

  bool get isEmpty =>
      assigned.isEmpty && managed.isEmpty && sharedReview.isEmpty;
}

/// Keeps assigned surveys as fetched. Shared review drops anything already
/// on the manage list so a Leader who also runs the group sees it once.
PersonalSurveyLists splitPersonalSurveyLists({
  required List<SurveyRequest> assigned,
  required List<SurveyRequest> managed,
  required List<SurveyRequest> shared,
}) {
  final managedIds = {for (final survey in managed) survey.id};
  return PersonalSurveyLists(
    assigned: List<SurveyRequest>.unmodifiable(assigned),
    managed: List<SurveyRequest>.unmodifiable(managed),
    sharedReview: List<SurveyRequest>.unmodifiable([
      for (final survey in shared)
        if (!managedIds.contains(survey.id)) survey,
    ]),
  );
}
