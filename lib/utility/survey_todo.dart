import '../models/survey_request.dart';

/// Assigned surveys this person has not submitted.
///
/// A draft and a past-due unsubmitted survey still count. Manager review
/// work stays off this count.
int surveyTodoCount({
  required List<SurveyRequest> surveys,
  required Map<String, SurveyProgress?> progressBySurveyId,
}) {
  var count = 0;
  for (final survey in surveys) {
    if (progressBySurveyId[survey.id]?.isSubmitted == true) continue;
    count += 1;
  }
  return count;
}
