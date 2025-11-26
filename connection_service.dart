import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'models/network_device.dart';
import 'models/network_message.dart';

enum ConnectionRole { host, client }

class ConnectionService {
  ConnectionRole? _role;
  ServerSocket? _serverSocket;
  Socket? _clientSocket;

  final _connectedClientsController = StreamController<List<Socket>>.broadcast();
  final _messagesController = StreamController<NetworkMessage>.broadcast();
  final _connectionStateController = StreamController<bool>.broadcast();

  final _connectedClients = <Socket>[];

  Stream<List<Socket>> get connectedClientsStream => _connectedClientsController.stream;
  Stream<NetworkMessage> get messagesStream => _messagesController.stream;
  Stream<bool> get connectionStateStream => _connectionStateController.stream;

  List<Socket> get connectedClients => List.unmodifiable(_connectedClients);
  bool get isHost => _role == ConnectionRole.host && _serverSocket != null;
  bool get isClient => _role == ConnectionRole.client && _clientSocket != null;
  bool get isConnected => isHost || isClient;
  int? get serverPort => _serverSocket?.port;

  Future<int> startHost({int port = 0}) async {
    if (_serverSocket != null) {
      throw StateError('Servidor já está rodando');
    }

    try {
      _role = ConnectionRole.host;
      _serverSocket = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      final assignedPort = _serverSocket!.port;

      _serverSocket!.listen(_handleClientConnection, onError: (error) => log('❌ Erro no servidor: $error'), onDone: () => log('🛑 Servidor encerrado'));

      _connectionStateController.add(true);
      log('✅ Servidor iniciado na porta $assignedPort');

      return assignedPort;
    } catch (e) {
      log('❌ Erro ao iniciar servidor: $e');
      _role = null;
      _serverSocket = null;
      rethrow;
    }
  }

  void _handleClientConnection(Socket client) {
    log('🔌 Cliente conectado: ${client.remoteAddress.address}:${client.remotePort}');

    _connectedClients.add(client);
    _connectedClientsController.add(List.unmodifiable(_connectedClients));

    client.listen(
      (data) => _handleReceivedData(data, client),
      onDone: () => _handleClientDisconnected(client),
      onError: (error) {
        log('❌ Erro no cliente ${client.remoteAddress.address}: $error');
        _handleClientDisconnected(client);
      },
    );
  }

  void _handleReceivedData(List<int> data, Socket client) {
    final rawMessage = String.fromCharCodes(data);
    final message = NetworkMessage.fromRaw(rawMessage);

    log('📨 Mensagem recebida de ${client.remoteAddress.address}: ${message.content}');
    _messagesController.add(message);
  }

  void _handleClientDisconnected(Socket client) {
    log('📴 Cliente desconectado: ${client.remoteAddress.address}');

    _connectedClients.remove(client);
    _connectedClientsController.add(List.unmodifiable(_connectedClients));

    client.close();
  }

  Future<void> stopHost() async {
    if (_serverSocket == null) return;

    try {
      for (final client in _connectedClients) {
        await client.close();
      }

      _connectedClients.clear();
      _connectedClientsController.add(List.unmodifiable(_connectedClients));

      await _serverSocket!.close();
      _serverSocket = null;
      _role = null;

      _connectionStateController.add(false);
      log('🛑 Servidor parado');
    } catch (e) {
      log('❌ Erro ao parar servidor: $e');
      rethrow;
    }
  }

  Future<void> connectToHost(NetworkDevice device, {Duration timeout = const Duration(seconds: 5)}) async {
    if (_clientSocket != null) {
      throw StateError('Já está conectado a um host');
    }

    try {
      _role = ConnectionRole.client;
      _clientSocket = await Socket.connect(device.hostname, device.port, timeout: timeout);

      _clientSocket!.listen(
        (data) => _handleReceivedData(data, _clientSocket!),
        onDone: () => _handleServerDisconnected(),
        onError: (error) {
          log('❌ Erro na conexão: $error');
          _handleServerDisconnected();
        },
      );

      _connectionStateController.add(true);
      log('✅ Conectado ao host ${device.hostname}:${device.port}');
    } catch (e) {
      log('❌ Erro ao conectar ao host: $e');
      _role = null;
      _clientSocket = null;
      rethrow;
    }
  }

  void _handleServerDisconnected() {
    log('📴 Desconectado do servidor');

    _clientSocket?.close();
    _clientSocket = null;
    _role = null;

    _connectionStateController.add(false);
  }

  Future<void> disconnectFromHost() async {
    if (_clientSocket == null) return;

    try {
      await _clientSocket!.close();
      _clientSocket = null;
      _role = null;

      _connectionStateController.add(false);
      log('🛑 Desconectado do host');
    } catch (e) {
      log('❌ Erro ao desconectar: $e');
      rethrow;
    }
  }

  void sendMessage(NetworkMessage message, {Socket? targetClient}) {
    final rawMessage = message.toRaw();

    if (isHost) {
      if (targetClient != null) {
        _sendToClient(targetClient, rawMessage);
      } else {
        _broadcastToAllClients(rawMessage);
      }
    } else if (isClient && _clientSocket != null) {
      _sendToClient(_clientSocket!, rawMessage);
    } else {
      log('⚠️ Não conectado - mensagem não enviada');
    }
  }

  void _sendToClient(Socket client, String message) {
    try {
      client.add(message.codeUnits);
      log('📤 Mensagem enviada para ${client.remoteAddress.address}');
    } catch (e) {
      log('❌ Erro ao enviar mensagem: $e');
    }
  }

  void _broadcastToAllClients(String message) {
    for (final client in _connectedClients) {
      _sendToClient(client, message);
    }
    log('📤 Mensagem enviada para todos os clientes (${_connectedClients.length})');
  }

  Future<void> disconnectClient(Socket client) async {
    if (!_connectedClients.contains(client)) return;

    try {
      await client.close();
      _connectedClients.remove(client);
      _connectedClientsController.add(List.unmodifiable(_connectedClients));

      log('🛑 Cliente desconectado manualmente');
    } catch (e) {
      log('❌ Erro ao desconectar cliente: $e');
      rethrow;
    }
  }

  Future<void> dispose() async {
    await stopHost();
    await disconnectFromHost();

    await _connectedClientsController.close();
    await _messagesController.close();
    await _connectionStateController.close();
  }
}
