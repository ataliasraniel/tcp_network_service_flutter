# 🌐 Network Layer - Arquitetura Reutilizável

Uma arquitetura de rede completa e desacoplada usando Streams, pronta para ser usada em qualquer projeto Flutter que precise de comunicação P2P via TCP/IP e mDNS (Bonjour).

## 📁 Estrutura

```
lib/network/
├── models/
│   ├── network_device.dart      # Representa um dispositivo na rede
│   └── network_message.dart     # Mensagens tipadas (ping, text, data, custom)
├── discovery_service.dart       # Gerencia broadcast e discovery (mDNS/Bonjour)
├── connection_service.dart      # Gerencia conexões TCP (host e client)
├── network_manager.dart         # API unificada (facade pattern)
└── network.dart                 # Barrel file para imports
```

## 🚀 Uso Rápido

### 1. Importar
```dart
import 'package:seu_app/network/network.dart';
```

### 2. Criar NetworkManager
```dart
final networkManager = NetworkManager();
```

### 3. Criar um Host
```dart
await networkManager.createHost(hostName: 'Meu Jogo');
```

### 4. Descobrir Hosts
```dart
await networkManager.startDiscovery();

// Escutar dispositivos descobertos
networkManager.devicesStream.listen((devices) {
  print('Dispositivos: ${devices.length}');
});
```

### 5. Conectar a um Host
```dart
final device = devices.first;
await networkManager.connectToDevice(device);
```

### 6. Enviar Mensagens
```dart
// Ping
networkManager.sendPing('Olá!');

// Texto
networkManager.sendText('Mensagem de chat');

// Dados customizados
networkManager.sendData('{"action": "move", "x": 10, "y": 20}');

// Para cliente específico (quando você é host)
networkManager.sendPing('Ping!', targetClient: socket);
```

### 7. Receber Mensagens
```dart
networkManager.messagesStream.listen((message) {
  switch (message.type) {
    case MessageType.ping:
      print('Ping: ${message.content}');
      break;
    case MessageType.text:
      print('Texto: ${message.content}');
      break;
    case MessageType.data:
      print('Dados: ${message.content}');
      break;
  }
});
```

## 📡 Streams Disponíveis

### `devicesStream`
Stream de dispositivos descobertos na rede.
```dart
Stream<List<NetworkDevice>> devicesStream
```

### `connectedClientsStream`
Stream de clientes conectados (quando você é host).
```dart
Stream<List<Socket>> connectedClientsStream
```

### `messagesStream`
Stream de todas as mensagens recebidas.
```dart
Stream<NetworkMessage> messagesStream
```

### `connectionStateStream`
Stream do estado de conexão (true = conectado, false = desconectado).
```dart
Stream<bool> connectionStateStream
```

## 🎮 Exemplo: Jogo Multiplayer

```dart
class MultiplayerGame {
  final NetworkManager _network = NetworkManager();
  
  Future<void> hostGame() async {
    await _network.createHost(hostName: 'Minha Partida');
    
    _network.connectedClientsStream.listen((clients) {
      print('Jogadores: ${clients.length}');
    });
    
    _network.messagesStream.listen((message) {
      if (message.type == MessageType.data) {
        _handleGameAction(message.content);
      }
    });
  }
  
  Future<void> joinGame(NetworkDevice host) async {
    await _network.connectToDevice(host);
  }
  
  void sendPlayerMove(int x, int y) {
    final data = '{"action": "move", "x": $x, "y": $y}';
    _network.sendData(data);
  }
  
  void _handleGameAction(String json) {
    // Processar ação do jogo
  }
}
```

## 🔧 API Completa

### NetworkManager

#### Métodos de Host
- `createHost({String? hostName, int port = 0})` - Cria um host e inicia broadcast
- `stopHost()` - Para o host e o broadcast

#### Métodos de Discovery
- `startDiscovery()` - Inicia busca por hosts na rede
- `stopDiscovery()` - Para a busca
- `clearDiscoveredDevices()` - Limpa lista de dispositivos

#### Métodos de Conexão
- `connectToDevice(NetworkDevice device)` - Conecta a um dispositivo
- `disconnect()` - Desconecta do host
- `disconnectClient(Socket client)` - Desconecta um cliente específico (quando é host)

#### Métodos de Mensagens
- `sendMessage(NetworkMessage message, {Socket? targetClient})`
- `sendPing(String message, {Socket? targetClient})`
- `sendText(String text, {Socket? targetClient})`
- `sendData(String data, {Socket? targetClient, Map<String, dynamic>? metadata})`

#### Propriedades
- `availableDevices` - Lista de dispositivos descobertos
- `connectedClients` - Lista de clientes conectados
- `isDiscovering` - Se está buscando hosts
- `isBroadcasting` - Se está fazendo broadcast
- `isHost` - Se é um host
- `isClient` - Se é um cliente
- `isConnected` - Se está conectado

### NetworkDevice

```dart
class NetworkDevice {
  final String id;
  final String name;
  final String hostname;
  final String displayAddress;
  final int port;
  final DeviceType type; // host, client, discovered
  final DateTime discoveredAt;
}
```

### NetworkMessage

```dart
enum MessageType { ping, text, data, custom }

class NetworkMessage {
  final MessageType type;
  final String content;
  final String? senderId;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;
}
```

## 🏗️ Arquitetura

### Padrões Utilizados
- **Facade Pattern**: `NetworkManager` fornece API unificada
- **Stream Pattern**: Comunicação reativa via Streams
- **Dependency Injection**: Serviços podem ser injetados
- **Single Responsibility**: Cada classe tem uma responsabilidade única

### Fluxo de Dados
```
NetworkManager (Facade)
    ↓
    ├── DiscoveryService (mDNS/Bonjour)
    │   └── Stream<List<NetworkDevice>>
    │
    └── ConnectionService (TCP Sockets)
        ├── Stream<List<Socket>> (clientes)
        ├── Stream<NetworkMessage> (mensagens)
        └── Stream<bool> (estado conexão)
```

## 🧪 Testabilidade

Todos os serviços podem ser mockados:

```dart
final mockDiscovery = MockDiscoveryService();
final mockConnection = MockConnectionService();

final networkManager = NetworkManager(
  discoveryService: mockDiscovery,
  connectionService: mockConnection,
);
```

## 📝 Boas Práticas

1. **Sempre dispose do NetworkManager**:
```dart
@override
void dispose() {
  _networkManager.dispose();
  super.dispose();
}
```

2. **Cancele subscriptions**:
```dart
StreamSubscription? _subscription;

@override
void dispose() {
  _subscription?.cancel();
  super.dispose();
}
```

3. **Trate erros**:
```dart
try {
  await networkManager.createHost();
} catch (e) {
  print('Erro: $e');
}
```

## 🔐 Segurança

> ⚠️ **Atenção**: Esta é uma implementação básica sem criptografia.
> Para produção, considere adicionar:
> - TLS/SSL para criptografia
> - Autenticação de dispositivos
> - Validação de mensagens
> - Rate limiting

## 📦 Dependências

```yaml
dependencies:
  bonsoir: ^6.0.1  # mDNS/Bonjour
```

## 🎯 Casos de Uso

- ✅ Jogos multiplayer local
- ✅ Chat P2P
- ✅ Compartilhamento de arquivos
- ✅ Controle remoto de dispositivos
- ✅ Sincronização de dados local
- ✅ IoT e automação residencial

## 📄 Licença

Esta arquitetura é open source e pode ser usada em qualquer projeto.
