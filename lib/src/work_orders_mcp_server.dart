import 'dart:convert';
import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit_dart_agents_cloudrun/src/schemas.dart';
import 'package:genkit_dart_agents_cloudrun/src/work_orders.dart';
import 'package:genkit_mcp/genkit_mcp.dart';

/// The MCP tool name the agent calls. MCP clients see it as `<server>/lookup_work_order`.
const lookupWorkOrderToolName = 'lookup_work_order';

/// The back office as an MCP server over Streamable HTTP, so any MCP client (this agent, an IDE, another
/// agent) can look work orders up the same way.
class WorkOrdersMcpServer {
  WorkOrdersMcpServer._(this._server, this._transport);

  final GenkitMcpServer _server;
  final StreamableHttpServerTransport _transport;

  /// Where an MCP client connects.
  Uri get url => Uri.parse('http://${_transport.address.address}:${_transport.port}/mcp');

  /// Starts the server on loopback. Port 0 picks a free one, which keeps it private inside the container.
  static Future<WorkOrdersMcpServer> start({WorkOrderBook? book, int port = 0}) async {
    final workOrders = book ?? WorkOrderBook();
    final ai = Genkit();
    ai.defineTool<WorkOrderLookup, String>(
      name: lookupWorkOrderToolName,
      description:
          'Looks up one field service work order by its id (for example WO-1042) and returns its site, asset, '
          'issue, status, assigned technician and booked slot as JSON.',
      inputSchema: WorkOrderLookup.$schema,
      fn: (input, _) async => .response(describeWorkOrder(workOrders.find(input.orderId), input.orderId)),
    );
    final server = createMcpServer(ai, McpServerOptions(name: 'work-orders', version: '0.1.0'));
    final transport = await StreamableHttpServerTransport.bind(address: InternetAddress.loopbackIPv4, port: port);
    await server.start(transport);
    return WorkOrdersMcpServer._(server, transport);
  }

  Future<void> close() async {
    await _server.close();
    await _transport.close();
  }
}

/// The tool's answer for [record]: JSON the model can quote, or a plain not-found line it can repeat to the user.
String describeWorkOrder(WorkOrderRecord? record, String requestedId) {
  if (record == null) return 'No work order with id "$requestedId".';
  return jsonEncode({
    'id': record.id,
    'site': record.site,
    'asset': record.asset,
    'issue': record.issue,
    'status': record.status.name,
    'technician': record.technician,
    'slot': record.slot,
  });
}
