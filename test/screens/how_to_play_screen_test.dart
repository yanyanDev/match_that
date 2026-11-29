// Spec §10 step 8d — How to play smoke tests (§7 D8, D10, D16). Written
// test-first.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:match_that/screens/how_to_play_screen.dart';

import '../helpers/setup_screen_helpers.dart';

/// The section headings, in order (the text the developer approved, D16).
const headings = [
  'THE IDEA',
  'TAKING TURNS',
  'SCORING',
  'THE TIMER',
  'TOO HARD?',
  'WINNING',
  'PAUSE MENU',
  'SUDDEN DEATH',
];

Future<void> pumpHowToPlay(WidgetTester tester) =>
    pumpWithSetup(tester, const HowToPlayScreen());

void main() {
  testWidgets('1. shows the title and starts with THE IDEA', (tester) async {
    await pumpHowToPlay(tester);

    expect(find.text('HOW TO PLAY'), findsOneWidget);
    expect(find.text('THE IDEA'), findsOneWidget);
    expect(find.textContaining('One phone, your board.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. every section is reachable by scrolling down (D16)', (
    tester,
  ) async {
    await pumpHowToPlay(tester);

    final list = tester.state<ScrollableState>(find.byType(Scrollable));

    // From the top each time: scroll down until the heading shows.
    for (final heading in headings) {
      list.position.jumpTo(0);
      await tester.pump();
      await tester.scrollUntilVisible(find.text(heading), 200);
      expect(find.text(heading), findsOneWidget);
    }
    // The last sentence of the last section.
    await tester.scrollUntilVisible(find.textContaining('shared win'), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. the menu choices are four separate lines (U8, D17)', (
    tester,
  ) async {
    await pumpHowToPlay(tester);

    await tester.scrollUntilVisible(find.text('PAUSE MENU'), 200);
    // scrollUntilVisible ends with a jump; pump a frame so the lines below
    // the heading count as on screen.
    await tester.pump();
    for (final choice in ['• Resume', '• Undo last call']) {
      await tester.scrollUntilVisible(find.textContaining(choice), 100);
      expect(find.textContaining(choice), findsOneWidget);
    }
    // The developer's approved wording (D16).
    for (final line in [
      '• End game: the current scores decide, and a tie still goes to sudden '
          'death. Needs at least one score.',
      '• New game: quit without a winner.',
    ]) {
      await tester.scrollUntilVisible(find.text(line), 100);
      expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets('4. Back returns to the page below (Setup)', (tester) async {
    await pumpHowToPlay(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HowToPlayScreen), findsNothing);
    expect(find.text(belowPage), findsOneWidget);
  });

  testWidgets('5. THE TIMER says more players get more time (§4, D16)', (
    tester,
  ) async {
    await pumpHowToPlay(tester);

    await tester.scrollUntilVisible(find.text('THE TIMER'), 200);
    await tester.pump();
    expect(
      find.textContaining(
        'Each trick gets one clock, shared by everyone. The more players, '
        'the more time.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('60-second'), findsNothing);
  });
}
