// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schemas.dart';

// **************************************************************************
// SchemaGenerator
// **************************************************************************

base class WorkOrderLookup {
  /// Creates a [WorkOrderLookup] from a JSON map.
  factory WorkOrderLookup.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  WorkOrderLookup._(this._json);

  WorkOrderLookup({required String orderId}) {
    _json = {'orderId': orderId};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [WorkOrderLookup].
  static const SchemanticType<WorkOrderLookup> $schema = _WorkOrderLookupTypeFactory();

  String get orderId {
    return _json['orderId'] as String;
  }

  set orderId(String value) {
    _json['orderId'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [WorkOrderLookup] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _WorkOrderLookupTypeFactory extends SchemanticType<WorkOrderLookup> {
  const _WorkOrderLookupTypeFactory();

  @override
  WorkOrderLookup parse(Object? json) {
    return WorkOrderLookup._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'WorkOrderLookup',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'orderId': <String, Object?>{
          'type': 'string',
          'description': 'The work order id, for example WO-1042',
        },
      },
      'required': ['orderId'],
    },
    dependencies: [],
  );
}

base class VisitBooking {
  /// Creates a [VisitBooking] from a JSON map.
  factory VisitBooking.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  VisitBooking._(this._json);

  VisitBooking({
    required String orderId,
    required String technician,
    required String slot,
  }) {
    _json = {'orderId': orderId, 'technician': technician, 'slot': slot};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [VisitBooking].
  static const SchemanticType<VisitBooking> $schema = _VisitBookingTypeFactory();

  String get orderId {
    return _json['orderId'] as String;
  }

  set orderId(String value) {
    _json['orderId'] = value;
  }

  String get technician {
    return _json['technician'] as String;
  }

  set technician(String value) {
    _json['technician'] = value;
  }

  String get slot {
    return _json['slot'] as String;
  }

  set slot(String value) {
    _json['slot'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [VisitBooking] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _VisitBookingTypeFactory extends SchemanticType<VisitBooking> {
  const _VisitBookingTypeFactory();

  @override
  VisitBooking parse(Object? json) {
    return VisitBooking._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'VisitBooking',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'orderId': <String, Object?>{
          'type': 'string',
          'description': 'The work order id, for example WO-1044',
        },
        'technician': <String, Object?>{
          'type': 'string',
          'description': 'The technician who drives out, for example Deniz',
        },
        'slot': <String, Object?>{
          'type': 'string',
          'description': 'The visit window, for example Thu 14:00-16:00',
        },
      },
      'required': ['orderId', 'technician', 'slot'],
    },
    dependencies: [],
  );
}

base class PartOrder {
  /// Creates a [PartOrder] from a JSON map.
  factory PartOrder.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  PartOrder._(this._json);

  PartOrder({required String orderId, required String part}) {
    _json = {'orderId': orderId, 'part': part};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [PartOrder].
  static const SchemanticType<PartOrder> $schema = _PartOrderTypeFactory();

  String get orderId {
    return _json['orderId'] as String;
  }

  set orderId(String value) {
    _json['orderId'] = value;
  }

  String get part {
    return _json['part'] as String;
  }

  set part(String value) {
    _json['part'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [PartOrder] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _PartOrderTypeFactory extends SchemanticType<PartOrder> {
  const _PartOrderTypeFactory();

  @override
  PartOrder parse(Object? json) {
    return PartOrder._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'PartOrder',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'orderId': <String, Object?>{
          'type': 'string',
          'description': 'The work order id, for example WO-1043',
        },
        'part': <String, Object?>{
          'type': 'string',
          'description': 'The spare part to order, for example Compressor start relay',
        },
      },
      'required': ['orderId', 'part'],
    },
    dependencies: [],
  );
}

base class DispatchQuestion {
  /// Creates a [DispatchQuestion] from a JSON map.
  factory DispatchQuestion.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  DispatchQuestion._(this._json);

  DispatchQuestion({
    required String question,
    String? approvalId,
    bool? approved,
  }) {
    _json = {
      'question': question,
      'approvalId': ?approvalId,
      'approved': ?approved,
    };
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [DispatchQuestion].
  static const SchemanticType<DispatchQuestion> $schema = _DispatchQuestionTypeFactory();

  String get question {
    return _json['question'] as String;
  }

  set question(String value) {
    _json['question'] = value;
  }

  /// Set to answer a pending approval: the `approvalId` an earlier answer returned.
  String? get approvalId {
    return _json['approvalId'] as String?;
  }

  /// Set to answer a pending approval: the `approvalId` an earlier answer returned.
  set approvalId(String? value) {
    if (value == null) {
      _json.remove('approvalId');
    } else {
      _json['approvalId'] = value;
    }
  }

  /// With [approvalId]: true runs the held tool call, false declines it.
  bool? get approved {
    return _json['approved'] as bool?;
  }

  /// With [approvalId]: true runs the held tool call, false declines it.
  set approved(bool? value) {
    if (value == null) {
      _json.remove('approved');
    } else {
      _json['approved'] = value;
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [DispatchQuestion] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _DispatchQuestionTypeFactory extends SchemanticType<DispatchQuestion> {
  const _DispatchQuestionTypeFactory();

  @override
  DispatchQuestion parse(Object? json) {
    return DispatchQuestion._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'DispatchQuestion',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'question': <String, Object?>{
          'type': 'string',
          'description': 'What the dispatcher or technician asks, in plain language',
        },
        'approvalId': <String, Object?>{'type': 'string'},
        'approved': <String, Object?>{'type': 'boolean'},
      },
      'required': ['question'],
    },
    dependencies: [],
  );
}

base class DispatchAnswer {
  /// Creates a [DispatchAnswer] from a JSON map.
  factory DispatchAnswer.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  DispatchAnswer._(this._json);

  DispatchAnswer({
    required String answer,
    required List<String> orderIds,
    String? approvalId,
  }) {
    _json = {'answer': answer, 'orderIds': orderIds, 'approvalId': ?approvalId};
  }

  late final Map<String, dynamic> _json;

  /// The JSON schema and type descriptor for [DispatchAnswer].
  static const SchemanticType<DispatchAnswer> $schema = _DispatchAnswerTypeFactory();

  String get answer {
    return _json['answer'] as String;
  }

  set answer(String value) {
    _json['answer'] = value;
  }

  /// The work order ids the agent looked up to answer, so the client can link them.
  List<String> get orderIds {
    return (_json['orderIds'] as List).cast<String>();
  }

  /// The work order ids the agent looked up to answer, so the client can link them.
  set orderIds(List<String> value) {
    _json['orderIds'] = value;
  }

  /// Set when the agent stopped before a tool that needs a person's OK; send it back with `approved`.
  String? get approvalId {
    return _json['approvalId'] as String?;
  }

  /// Set when the agent stopped before a tool that needs a person's OK; send it back with `approved`.
  set approvalId(String? value) {
    if (value == null) {
      _json.remove('approvalId');
    } else {
      _json['approvalId'] = value;
    }
  }

  @override
  String toString() {
    return _json.toString();
  }

  /// Serializes this [DispatchAnswer] to a JSON map.
  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _DispatchAnswerTypeFactory extends SchemanticType<DispatchAnswer> {
  const _DispatchAnswerTypeFactory();

  @override
  DispatchAnswer parse(Object? json) {
    return DispatchAnswer._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'DispatchAnswer',
    definition: <String, Object?>{
      'type': 'object',
      'properties': <String, Object?>{
        'answer': <String, Object?>{'type': 'string'},
        'orderIds': <String, Object?>{
          'type': 'array',
          'items': <String, Object?>{'type': 'string'},
        },
        'approvalId': <String, Object?>{'type': 'string'},
      },
      'required': ['answer', 'orderIds'],
    },
    dependencies: [],
  );
}
