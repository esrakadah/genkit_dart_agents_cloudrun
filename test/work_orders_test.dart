import 'dart:convert';

import 'package:genkit_dart_agents_cloudrun/genkit_dart_agents_cloudrun.dart';
import 'package:test/test.dart';

void main() {
  final book = WorkOrderBook();

  test('finds an order by id, ignoring case and spaces', () {
    expect(book.find(' wo-1042 ')?.site, 'Northwind Bakery, Seyhan');
  });

  test('an unknown id finds nothing', () {
    expect(book.find('WO-9999'), isNull);
  });

  test('lists the orders in one status', () {
    expect(book.withStatus(WorkOrderStatus.open).map((record) => record.id), ['WO-1044']);
  });

  test('the tool answer is JSON with every field, or a plain not-found line', () {
    final json = jsonDecode(describeWorkOrder(book.find('WO-1043'), 'WO-1043')) as Map<String, dynamic>;
    expect(json, containsPair('status', 'waitingForParts'));
    expect(json, containsPair('slot', null));
    expect(describeWorkOrder(null, 'WO-9999'), 'No work order with id "WO-9999".');
  });
}
