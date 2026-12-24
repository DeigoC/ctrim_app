import '../models/survey_request.dart';

/// Assigned surveys this person still needs to submit.
///
/// A draft and a past-due unsubmitted survey still count. While a survey is
/// unlocked, a submit from before the unlock still counts until they submit
/// again. Manager review work stays off this count.
int surveyTodoCount({
  required List<SurveyRequest> surveys,
  required Map<String, SurveyProgress?> progressBySurveyId,
}) {
  var count = 0;
  for (final survey in surveys) {
    if (!survey.progressNeedsAnswer(progressBySurveyId[survey.id])) continue;
    count += 1;
  }
  return count;
}
