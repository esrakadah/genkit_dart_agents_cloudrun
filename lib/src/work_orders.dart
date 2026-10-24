/// The field service back office the agent reads from. Every record here is made up for the demo.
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
}

/// Read-only lookups over the demo work orders.
class WorkOrderBook {
  WorkOrderBook([List<WorkOrderRecord> records = demoWorkOrders])
    : _byId = {for (final record in records) _normalise(record.id): record};

  final Map<String, WorkOrderRecord> _byId;

  /// The order with [id], ignoring case and surrounding spaces, or null when there is none.
  WorkOrderRecord? find(String id) => _byId[_normalise(id)];

  /// Every order in [status], in id order.
  List<WorkOrderRecord> withStatus(WorkOrderStatus status) =>
      _byId.values.where((record) => record.status == status).toList()..sort((a, b) => a.id.compareTo(b.id));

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
