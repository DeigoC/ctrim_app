/// Result-mode keys for listing fades.
///
/// Search typing stays live. The key changes only when the result mode
/// changes: empty vs non-empty query, hits vs empty, fallback on/off,
/// refine / location / sort, or cell-group name vs postcode-ranked results.
class ListingMotionKey {
  ListingMotionKey._();

  static String people({
    required bool searching,
    required bool empty,
    required bool fallback,
    required String refine,
  }) {
    return '${searching ? 'q' : 'browse'}|'
        '${empty ? 'empty' : 'hits'}|'
        '${fallback ? 'fallback' : 'refined'}|'
        '$refine';
  }

  static String peopleRefine({
    required String location,
    required bool servingOnly,
    required bool placeholdersOnly,
    required bool showInactive,
    required String sort,
    required Iterable<String> roles,
    required Iterable<String> tagIDs,
    bool selectedOnly = false,
  }) {
    final roleNames = roles.toList()..sort();
    final tags = tagIDs.toList()..sort();
    return '$location|$servingOnly|$placeholdersOnly|$showInactive|'
        '$sort|${roleNames.join(',')}|${tags.join(',')}|$selectedOnly';
  }

  static String templates({
    required bool searching,
    required bool empty,
    required String location,
  }) {
    return '${searching ? 'q' : 'browse'}|'
        '${empty ? 'empty' : 'hits'}|'
        '$location';
  }

  static String cellGroups({
    required String mode,
    required bool empty,
  }) {
    return '$mode|${empty ? 'empty' : 'hits'}';
  }

  static String related({
    required String relation,
    required String sort,
    required String time,
    required bool empty,
  }) {
    return '$relation|$sort|$time|${empty ? 'empty' : 'hits'}';
  }

  static String teamRota({
    required String location,
    required Iterable<String> tagIDs,
    required bool needsPeople,
    required bool sharedResponsibilities,
    required bool empty,
  }) {
    final tags = tagIDs.toList()..sort();
    return '$location|${tags.join(',')}|'
        '$needsPeople|$sharedResponsibilities|'
        '${empty ? 'empty' : 'hits'}';
  }
}
