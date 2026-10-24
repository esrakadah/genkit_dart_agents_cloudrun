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

base class DispatchQuestion {
  /// Creates a [DispatchQuestion] from a JSON map.
  factory DispatchQuestion.fromJson(Map<String, dynamic> json) => $schema.parse(json);

  DispatchQuestion._(this._json);

  DispatchQuestion({required String question}) {
    _json = {'question': question};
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

  DispatchAnswer({required String answer, required List<String> orderIds}) {
    _json = {'answer': answer, 'orderIds': orderIds};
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
      },
      'required': ['answer', 'orderIds'],
    },
    dependencies: [],
  );
}
