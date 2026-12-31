import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/widgets/common/listing_feed_fade.dart';

void main() {
  testWidgets('mode-key change starts the sliver fade; same key does not',
      (tester) async {
    var key = 'browse';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  TextButton(
                    onPressed: () => setState(() => key = 'search'),
                    child: const Text('Change mode'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Same mode'),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        ListingFeedFade(
                          motionKey: key,
                          sliver: const SliverToBoxAdapter(
                            child: Text('Feed'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
          .opacity
          .value,
      1,
    );

    await tester.tap(find.text('Same mode'));
    await tester.pump();
    expect(
      tester
          .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
          .opacity
          .value,
      1,
    );

    await tester.tap(find.text('Change mode'));
    await tester.pump();
    expect(
      tester
          .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
          .opacity
          .value,
      lessThan(1),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester
          .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
          .opacity
          .value,
      1,
    );
  });

  testWidgets('reduced motion skips the listing fade duration', (tester) async {
    var key = 'a';
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => key = 'b'),
                      child: const Text('Change'),
                    ),
                    ListingFeedFadeBox(
                      motionKey: key,
                      child: const Text('Body'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Change'));
    await tester.pump();
    expect(
      tester
          .widget<FadeTransition>(
            find.byKey(const ValueKey<String>('listing-feed-fade-box')),
          )
          .opacity
          .value,
      1,
    );
  });
}
