import '../models/event/event_metadata.dart';

/// After a related-post picker closes.
///
/// Save opens the new post with `context.go`, which can dispose the parent.
/// When that page is still open, merge cached [ChildrenIDs] so a later Save
/// does not drop the new child.
class RelatedPostCreateReturn {
  RelatedPostCreateReturn._();

  /// Merges [cached] children into [page] when the parent is still mounted.
  ///
  /// Returns false when the caller must not touch the disposed page.
  static bool syncChildrenIfMounted({
    required bool mounted,
    required EventMetadata page,
    required EventMetadata? cached,
  }) {
    if (!mounted) return false;
    if (cached == null) return true;
    for (final childId in cached.childrenPostIDs) {
      if (!page.childrenPostIDs.contains(childId)) {
        page.childrenPostIDs.add(childId);
      }
    }
    return true;
  }
}
