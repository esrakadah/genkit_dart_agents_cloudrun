import 'package:schemantic/schemantic.dart';

part 'schemas.g.dart';

@Schema()
abstract class $WorkOrderLookup {
  @StringField(description: 'The work order id, for example WO-1042')
  String get orderId;
}

@Schema()
abstract class $VisitBooking {
  @StringField(description: 'The work order id, for example WO-1044')
  String get orderId;

  @StringField(description: 'The technician who drives out, for example Deniz')
  String get technician;

  @StringField(description: 'The visit window, for example Thu 14:00-16:00')
  String get slot;
}

@Schema()
abstract class $PartOrder {
  @StringField(description: 'The work order id, for example WO-1043')
  String get orderId;

  @StringField(description: 'The spare part to order, for example Compressor start relay')
  String get part;
}

@Schema()
abstract class $DispatchQuestion {
  @StringField(description: 'What the dispatcher or technician asks, in plain language')
  String get question;

  /// Set to answer a pending approval: the `approvalId` an earlier answer returned.
  String? get approvalId;

  /// With [approvalId]: true runs the held tool call, false declines it.
  bool? get approved;
}

@Schema()
abstract class $DispatchAnswer {
  String get answer;

  /// The work order ids the agent looked up to answer, so the client can link them.
  List<String> get orderIds;

  /// Set when the agent stopped before a tool that needs a person's OK; send it back with `approved`.
  String? get approvalId;
}
