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

  test('booking a visit assigns the technician and slot and marks the order scheduled', () {
    final updated = WorkOrderBook().scheduleVisit('wo-1044', technician: 'Deniz', slot: 'Thu 14:00-16:00');
    expect(updated?.status, WorkOrderStatus.scheduled);
    expect(updated?.technician, 'Deniz');
    expect(updated?.slot, 'Thu 14:00-16:00');
  });

  test('ordering a part records it and marks the order waiting for parts', () {
    final orders = WorkOrderBook();
    orders.orderPart('WO-1044', part: 'Heating element 3 kW');
    expect(orders.find('WO-1044')?.orderedPart, 'Heating element 3 kW');
    expect(orders.find('WO-1044')?.status, WorkOrderStatus.waitingForParts);
  });

  test('changing an unknown order changes nothing', () {
    expect(WorkOrderBook().orderPart('WO-9999', part: 'Fan'), isNull);
  });

  test('the tool answer is JSON with every field, or a plain not-found line', () {
    final json = jsonDecode(describeWorkOrder(book.find('WO-1043'), 'WO-1043')) as Map<String, dynamic>;
    expect(json, containsPair('status', 'waitingForParts'));
    expect(json, containsPair('slot', null));
    expect(describeWorkOrder(null, 'WO-9999'), 'No work order with id "WO-9999".');
  });
}
