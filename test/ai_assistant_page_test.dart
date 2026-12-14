import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_assistant_page.dart';

Future<void> openAssistant(
  WidgetTester tester,
  Future<String> Function(String) askQuestion,
) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: AiAssistantPage(askQuestion: askQuestion)),
  );
  await tester.pumpAndSettle();
}

Finder response(String text) => find.byWidgetPredicate(
  (widget) => widget is MarkdownBody && widget.data == text,
);

void main() {
  testWidgets('shows welcome message and four suggested questions', (
    tester,
  ) async {
    await openAssistant(tester, (_) async => 'Unused');
    expect(find.text('AI Hotel Assistant'), findsOneWidget);
    expect(find.text('Find your perfect stay'), findsOneWidget);
    expect(find.text('Powered by Gemini AI'), findsOneWidget);
    expect(find.byType(ActionChip), findsNWidgets(4));
    expect(find.byType(MarkdownBody), findsOneWidget);
  });

  testWidgets('ignores blank questions', (tester) async {
    var calls = 0;
    await openAssistant(tester, (_) async {
      calls++;
      return 'Unused';
    });
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(ActionChip), findsNWidgets(4));
  });

  testWidgets('rejects questions longer than 1000 characters', (tester) async {
    var calls = 0;
    await openAssistant(tester, (_) async {
      calls++;
      return 'Unused';
    });
    await tester.enterText(
      find.byType(TextField),
      List.filled(1001, 'a').join(),
    );
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Please enter a shorter question.'), findsOneWidget);
  });

  testWidgets('sends trimmed question and displays Markdown response', (
    tester,
  ) async {
    final questions = <String>[];
    const answer = '**Test Hotel** costs RM95 per night.';
    await openAssistant(tester, (question) async {
      questions.add(question);
      return answer;
    });
    await tester.enterText(find.byType(TextField), '  Cheapest hotel?  ');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(questions, ['Cheapest hotel?']);
    expect(find.text('Cheapest hotel?'), findsOneWidget);
    expect(response(answer), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets('suggestion sends question and disables input while loading', (
    tester,
  ) async {
    final pending = Completer<String>();
    final questions = <String>[];
    await openAssistant(tester, (question) {
      questions.add(question);
      return pending.future;
    });
    await tester.tap(find.text('Which hotel is the cheapest?'));
    await tester.pump();
    expect(questions, ['Which hotel is the cheapest?']);
    expect(find.text('AI is thinking...'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.send))
          .onPressed,
      isNull,
    );
    pending.complete('Test Hotel is the cheapest.');
    await tester.pumpAndSettle();
    expect(response('Test Hotel is the cheapest.'), findsOneWidget);
    expect(find.text('AI is thinking...'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });

  testWidgets('shows fallback message when request throws', (tester) async {
    await openAssistant(tester, (_) async => throw StateError('Test failure'));
    await tester.enterText(find.byType(TextField), 'Any hotels?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(
      response('Sorry, something went wrong. Please try again.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });
}
