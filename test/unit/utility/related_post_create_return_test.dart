import 'package:ctrim_app/models/event/event_metadata.dart';
import 'package:ctrim_app/utility/related_post_create_return.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a disposed parent is left alone', () {
    final page = EventMetadata(authorUID: 'ada');
    final cached = EventMetadata(authorUID: 'ada')
      ..childrenPostIDs.add('child-1');

    expect(
      RelatedPostCreateReturn.syncChildrenIfMounted(
        mounted: false,
        page: page,
        cached: cached,
      ),
      isFalse,
    );
    expect(page.childrenPostIDs, isEmpty);
  });

  test('an open parent picks up the new child from the session cache', () {
    final page = EventMetadata(authorUID: 'ada');
    final cached = EventMetadata(authorUID: 'ada')
      ..childrenPostIDs.add('child-1');

    expect(
      RelatedPostCreateReturn.syncChildrenIfMounted(
        mounted: true,
        page: page,
        cached: cached,
      ),
      isTrue,
    );
    expect(page.childrenPostIDs, ['child-1']);
  });

  test('an open parent with no cached metadata still rebuilds', () {
    final page = EventMetadata(authorUID: 'ada');

    expect(
      RelatedPostCreateReturn.syncChildrenIfMounted(
        mounted: true,
        page: page,
        cached: null,
      ),
      isTrue,
    );
    expect(page.childrenPostIDs, isEmpty);
  });
}
