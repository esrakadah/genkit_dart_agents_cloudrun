/// The field service back office the agent reads from and writes to. Every record here is made up for the demo.
library;

/// The state of a work order in the dispatcher's queue.
enum WorkOrderStatus { open, scheduled, inProgress, waitingForParts, done }

/// One job a technician drives to.
class WorkOrderRecord {
  const WorkOrderRecord({
    required this.id,
    required this.site,
    required this.asset,
    required this.issue,
    required this.status,
    required this.technician,
    required this.slot,
    this.orderedPart,
  });

  final String id;
  final String site;
  final String asset;
  final String issue;
  final WorkOrderStatus status;

  /// Null while the order is still unassigned.
  final String? technician;

  /// The booked visit, for example `Tue 10:00-12:00`; null while unscheduled.
  final String? slot;

  /// The spare part on order for this job, for example `Compressor relay`; null when none is.
  final String? orderedPart;

  WorkOrderRecord copyWith({WorkOrderStatus? status, String? technician, String? slot, String? orderedPart}) =>
      WorkOrderRecord(
        id: id,
        site: site,
        asset: asset,
        issue: issue,
        status: status ?? this.status,
        technician: technician ?? this.technician,
        slot: slot ?? this.slot,
        orderedPart: orderedPart ?? this.orderedPart,
      );
}

/// The demo work orders, held in memory: a booking or a part order lasts until the process restarts.
class WorkOrderBook {
  WorkOrderBook([List<WorkOrderRecord> records = demoWorkOrders])
    : _byId = {for (final record in records) _normalise(record.id): record};

  final Map<String, WorkOrderRecord> _byId;

  /// The order with [id], ignoring case and surrounding spaces, or null when there is none.
  WorkOrderRecord? find(String id) => _byId[_normalise(id)];

  /// Every order in [status], in id order.
  List<WorkOrderRecord> withStatus(WorkOrderStatus status) =>
      _byId.values.where((record) => record.status == status).toList()..sort((a, b) => a.id.compareTo(b.id));

  /// Books [technician] for [slot] on order [id] and marks it scheduled. Null when there is no such order.
  WorkOrderRecord? scheduleVisit(String id, {required String technician, required String slot}) =>
      _update(id, (record) => record.copyWith(status: WorkOrderStatus.scheduled, technician: technician, slot: slot));

  /// Orders [part] for order [id] and marks it waiting for parts. Null when there is no such order.
  WorkOrderRecord? orderPart(String id, {required String part}) =>
      _update(id, (record) => record.copyWith(status: WorkOrderStatus.waitingForParts, orderedPart: part));

  WorkOrderRecord? _update(String id, WorkOrderRecord Function(WorkOrderRecord record) change) {
    final key = _normalise(id);
    final record = _byId[key];
    if (record == null) return null;
    return _byId[key] = change(record);
  }

  static String _normalise(String id) => id.trim().toUpperCase();
}

const demoWorkOrders = <WorkOrderRecord>[
  WorkOrderRecord(
    id: 'WO-1042',
    site: 'Northwind Bakery, Seyhan',
    asset: 'Walk-in cooler',
    issue: 'Cooler holds 9 °C instead of 4 °C since the night shift',
    status: WorkOrderStatus.scheduled,
    technician: 'Deniz',
    slot: 'Tue 10:00-12:00',
  ),
  WorkOrderRecord(
    id: 'WO-1043',
    site: 'Lumen Pharmacy, Çukurova',
    asset: 'Rooftop AC unit',
    issue: 'Compressor trips after ten minutes',
    status: WorkOrderStatus.waitingForParts,
    technician: 'Ece',
    slot: null,
    orderedPart: 'Compressor start relay',
  ),
  WorkOrderRecord(
    id: 'WO-1044',
    site: 'Harbor Gym, Yüreğir',
    asset: 'Water heater',
    issue: 'No hot water in the women’s showers',
    status: WorkOrderStatus.open,
    technician: null,
    slot: null,
  ),
];
