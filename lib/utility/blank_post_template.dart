import '../models/post_template.dart';
import 'notifications/notification_topics.dart';

/// In-memory blank template used by the create-post picker.
///
/// It is not stored in Firestore. Cold `/posts/new?template=blank` rebuilds
/// the same draft.
class BlankPostTemplate {
  BlankPostTemplate._();

  static const String id = 'blank';

  static PostTemplate create() {
    final Map<String, dynamic> templateData = {
      'Title': 'Blank Template',
      'Description': "A clean slate. Edit to your heart's content!",
      'HeadTitle': 'Blank Template',
      'Body': r'[{"insert":"Hello, time to start writing!\n"}]',
      'Location': 'Belfast',
      'Category': PostTemplateCategory.service.firestoreValue,
      'Topics': [NotificationTopics.locationUmbrella('Belfast')],
      'TagIDs': <String>[],
      'CellGroupIDs': <String>[],
      'ExpectedAttendeeUserIDs': <String>[],
      'Contributors': [],
      'LeadSpeakerUID': null,
      'AllDay': false,
      'Online': false,
      'Address': '',
      'MapLink': '',
      'StartTime': null,
      'FinishTime': null,
      'Media': [],
      'HeadMedia': List<Map<String, dynamic>>.empty(),
      'Roles': List<Map<String, dynamic>>.empty(),
    };
    return PostTemplate.fromMap(true, id, templateData);
  }
}
