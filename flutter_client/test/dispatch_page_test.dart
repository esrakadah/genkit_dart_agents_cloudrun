import 'dart:convert';

import 'package:dispatch_client/dispatch_client.dart';
import 'package:dispatch_client/dispatch_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
}
