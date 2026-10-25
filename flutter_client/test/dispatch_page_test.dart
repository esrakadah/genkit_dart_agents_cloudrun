import 'dart:async';
import 'dart:convert';

import 'package:dispatch_client/dispatch_client.dart';
import 'package:dispatch_client/dispatch_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const heldQuestion = 'Order a heating element for WO-1044';
const heldAnswer = 'Ordering "Heating element 3 kW" for WO-1044 needs your approval.';
const approvalId = 'approval-1';

http.Response flowResponse(Map<String, Object?> result) => http.Response(
  jsonEncode({'result': result}),
  200,
  headers: {'content-type': 'application/json'},
);

http.Response heldResponse() => flowResponse({
  'answer': heldAnswer,
  'orderIds': ['WO-1044'],
  'approvalId': approvalId,
});

void main() {
  Future<void> pumpPage(WidgetTester tester, MockClient httpClient) => tester.pumpWidget(
    MaterialApp(
      home: DispatchPage(
        client: DispatchClient(baseUrl: Uri.parse('http://agent.test/'), httpClient: httpClient),
      ),
    ),
  );

  testWidgets('asks the flow and shows the answer with the looked-up orders', (tester) async {
    http.Request? sent;
    final httpClient = MockClient((request) async {
      sent = request;
      return http.Response(
        jsonEncode({
          'result': {
            'answer': 'WO-1043 is waiting for parts.',
            'orderIds': ['WO-1043'],
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    await pumpPage(tester, httpClient);

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(sent?.url.toString(), 'http://agent.test/dispatchAgent');
    expect(jsonDecode(sent!.body), {
      'data': {'question': 'What is the status of WO-1043?'},
    });
    expect(find.text('WO-1043 is waiting for parts.'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'WO-1043'), findsOneWidget);
  });

  testWidgets('a failing server shows the error instead of an answer', (tester) async {
    await pumpPage(tester, MockClient((_) async => http.Response('boom', 500)));

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(find.byType(Card), findsNothing);
    expect(find.textContaining('500'), findsOneWidget);
  });

  Future<void> askHeldQuestion(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), heldQuestion);
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
  }

  ButtonStyleButton buttonLabelled(WidgetTester tester, String label) => tester.widget<ButtonStyleButton>(
    find.ancestor(of: find.text(label), matching: find.bySubtype<ButtonStyleButton>()),
  );

  testWidgets('a held part order shows Approve and Decline with accessible tap targets', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester, MockClient((_) async => heldResponse()));

    await askHeldQuestion(tester);

    expect(find.text(heldAnswer), findsOneWidget);
    expect(find.bySemanticsLabel('Approve part order'), findsOneWidget);
    expect(find.bySemanticsLabel('Decline part order'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    semantics.dispose();
  });

  for (final (label, approved, decided) in [
    ('Approve', true, 'Ordered "Heating element 3 kW" for WO-1044.'),
    ('Decline', false, 'Did not order the part for WO-1044.'),
  ]) {
    testWidgets('$label sends the approvalId with approved: $approved and shows the new answer', (tester) async {
      final sentBodies = <Object?>[];
      final httpClient = MockClient((request) async {
        sentBodies.add(jsonDecode(request.body));
        return sentBodies.length == 1
            ? heldResponse()
            : flowResponse({
                'answer': decided,
                'orderIds': ['WO-1044'],
              });
      });
      await pumpPage(tester, httpClient);
      await askHeldQuestion(tester);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(sentBodies.last, {
        'data': {'question': heldQuestion, 'approvalId': approvalId, 'approved': approved},
      });
      expect(find.text(decided), findsOneWidget);
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Decline'), findsNothing);
    });
  }

  testWidgets('both buttons are disabled while the decision is in flight', (tester) async {
    final decision = Completer<http.Response>();
    var calls = 0;
    final httpClient = MockClient((_) async => ++calls == 1 ? heldResponse() : decision.future);
    await pumpPage(tester, httpClient);
    await askHeldQuestion(tester);

    await tester.tap(find.text('Approve'));
    await tester.pump();

    expect(buttonLabelled(tester, 'Approve').enabled, isFalse);
    expect(buttonLabelled(tester, 'Decline').enabled, isFalse);
    expect(buttonLabelled(tester, 'Ask').enabled, isFalse);
    expect(find.text(heldAnswer), findsOneWidget);

    await tester.tap(find.text('Decline'), warnIfMissed: false);
    expect(calls, 2);

    decision.complete(flowResponse({'answer': 'Ordered.', 'orderIds': <String>[]}));
    await tester.pumpAndSettle();
    expect(find.text('Ordered.'), findsOneWidget);
  });

  testWidgets('an answer without an approvalId shows no approval buttons', (tester) async {
    await pumpPage(
      tester,
      MockClient(
        (_) async => flowResponse({
          'answer': 'WO-1043 is waiting for parts.',
          'orderIds': ['WO-1043'],
        }),
      ),
    );

    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(find.text('WO-1043 is waiting for parts.'), findsOneWidget);
    expect(find.text('Approve'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });
}
