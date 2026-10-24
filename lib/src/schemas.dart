import 'package:schemantic/schemantic.dart';

part 'schemas.g.dart';

@Schema()
abstract class $WorkOrderLookup {
  @StringField(description: 'The work order id, for example WO-1042')
  String get orderId;
}

@Schema()
abstract class $DispatchQuestion {
  @StringField(description: 'What the dispatcher or technician asks, in plain language')
  String get question;
}

@Schema()
abstract class $DispatchAnswer {
  String get answer;

  /// The work order ids the agent looked up to answer, so the client can link them.
  List<String> get orderIds;
}
