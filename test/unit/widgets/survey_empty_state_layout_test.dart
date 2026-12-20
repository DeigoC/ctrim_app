import 'package:ctrim_app/widgets/responsive_content.dart';
import 'package:ctrim_app/widgets/surveys/survey_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const title = 'Nothing to answer';
  const body =
      'When a cell group asks you for written answers, they show up here.';

  testWidgets('empty survey sliver paints the inbox copy', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // SliverFillRemaining asks for an intrinsic height. ResponsiveContent
    // uses LayoutBuilder, which cannot provide one, and the empty copy
    // never paints. Match the bulletin: SliverToBoxAdapter + padding.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(title: Text('Your surveys')),
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: SurveyEmptyState(
                      icon: Icons.edit_note_rounded,
                      title: title,
                      body: body,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text(title), findsOneWidget);
    expect(find.text(body), findsOneWidget);
  });
}
