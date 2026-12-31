import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/utility/listing_motion_key.dart';

void main() {
  test('people key ignores later letters inside an active query', () {
    final first = ListingMotionKey.people(
      searching: true,
      empty: false,
      fallback: false,
      refine: 'Belfast',
    );
    final second = ListingMotionKey.people(
      searching: true,
      empty: false,
      fallback: false,
      refine: 'Belfast',
    );
    expect(first, second);
  });

  test('people key changes when search starts or hits empty', () {
    final browse = ListingMotionKey.people(
      searching: false,
      empty: false,
      fallback: false,
      refine: 'Belfast',
    );
    final searching = ListingMotionKey.people(
      searching: true,
      empty: false,
      fallback: false,
      refine: 'Belfast',
    );
    final empty = ListingMotionKey.people(
      searching: true,
      empty: true,
      fallback: false,
      refine: 'Belfast',
    );
    expect(browse, isNot(searching));
    expect(searching, isNot(empty));
  });

  test('template key changes on location and stays put while typing', () {
    final all = ListingMotionKey.templates(
      searching: true,
      empty: false,
      location: 'All',
    );
    final belfast = ListingMotionKey.templates(
      searching: true,
      empty: false,
      location: 'Belfast',
    );
    expect(all, isNot(belfast));
    expect(
      all,
      ListingMotionKey.templates(
        searching: true,
        empty: false,
        location: 'All',
      ),
    );
  });
}
