import 'package:ctrim_app/widgets/posts/bulk_create_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows one helper and keeps a border-first card', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BulkCreateSectionCard(
            icon: Icons.calendar_today_outlined,
            title: 'Days of week',
            helper: 'A post on each selected day, every week.',
            child: Text('Monday'),
          ),
        ),
      ),
    );

    expect(find.text('Days of week'), findsOneWidget);
    expect(
        find.text('A post on each selected day, every week.'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.elevation, 0);
  });
}
