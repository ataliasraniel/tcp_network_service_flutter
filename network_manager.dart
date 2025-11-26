import 'dart:async';
import 'dart:io';
import 'connection_service.dart';
import 'discovery_service.dart';
import 'models/network_device.dart';
import 'models/network_message.dart';

class NetworkManager {
  final DiscoveryService _discoveryService;
  final ConnectionService _connectionService;

  NetworkManager({DiscoveryService? discoveryService, ConnectionService? connectionService}) : _discoveryService = discoveryService ?? DiscoveryService(), _connectionService = connectionService ?? ConnectionService();

  Stream<List<NetworkDevice>> get devicesStream => _discoveryService.devicesStream;
  Stream<List<Socket>> get connectedClientsStream => _connectionService.connectedClientsStream;
  Stream<NetworkMessage> get messagesStream => _connectionService.messagesStream;
  Stream<bool> get connectionStateStream => _connectionService.connectionStateStream;

  List<NetworkDevice> get availableDevices => _discoveryService.devices;
  List<Socket> get connectedClients => _connectionService.connectedClients;

  bool get isDiscovering => _discoveryService.isDiscovering;
  bool get isBroadcasting => _discoveryService.isBroadcasting;
  bool get isHost => _connectionService.isHost;
  bool get isClient => _connectionService.isClient;
  bool get isConnected => _connectionService.isConnected;

  Future<void> createHost({String? hostName, int port = 0, String serviceType = DiscoveryService.defaultServiceType}) async {
    final assignedPort = await _connectionService.startHost(port: port);

    final finalHostName = hostName ?? _generateHostName();

    await _discoveryService.startBroadcast(name: finalHostName, port: assignedPort, serviceType: serviceType);
  }

  Future<void> stopHost() async {
    await _discoveryService.stopBroadcast();
    await _connectionService.stopHost();
  }

  Future<void> startDiscovery({String serviceType = DiscoveryService.defaultServiceType}) async {
    await _discoveryService.startDiscovery(serviceType: serviceType);
  }

  Future<void> stopDiscovery() async {
    await _discoveryService.stopDiscovery();
  }

  void clearDiscoveredDevices() {
    _discoveryService.clearDevices();
  }

  Future<void> connectToDevice(NetworkDevice device, {Duration timeout = const Duration(seconds: 5)}) async {
    await _connectionService.connectToHost(device, timeout: timeout);
  }

  Future<void> disconnect() async {
    await _connectionService.disconnectFromHost();
  }

  void sendMessage(NetworkMessage message, {Socket? targetClient}) {
    _connectionService.sendMessage(message, targetClient: targetClient);
  }

  void sendPing(String message, {Socket? targetClient}) {
    final pingMessage = NetworkMessage.ping(message);
    sendMessage(pingMessage, targetClient: targetClient);
  }

  void sendText(String text, {Socket? targetClient}) {
    final textMessage = NetworkMessage.text(text);
    sendMessage(textMessage, targetClient: targetClient);
  }

  void sendData(String data, {Socket? targetClient, Map<String, dynamic>? metadata}) {
    final dataMessage = NetworkMessage.data(data, metadata: metadata);
    sendMessage(dataMessage, targetClient: targetClient);
  }

  Future<void> disconnectClient(Socket client) async {
    await _connectionService.disconnectClient(client);
  }

  String _generateHostName() {
    final timestamp = DateTime.now().millisecondsSinceEpoch % 10000;
    return 'Host_$timestamp';
  }

  Future<void> dispose() async {
    await _discoveryService.dispose();
    await _connectionService.dispose();
  }
}
