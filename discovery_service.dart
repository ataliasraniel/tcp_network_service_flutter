import 'dart:async';
import 'dart:developer';
import 'package:bonsoir/bonsoir.dart';
import 'models/network_device.dart';

class DiscoveryService {
  static const String defaultServiceType = '_mygame._tcp';

  BonsoirDiscovery? _discovery;
  BonsoirBroadcast? _broadcast;

  final _devicesController = StreamController<List<NetworkDevice>>.broadcast();
  final _devices = <NetworkDevice>[];

  Stream<List<NetworkDevice>> get devicesStream => _devicesController.stream;
  List<NetworkDevice> get devices => List.unmodifiable(_devices);
  bool get isDiscovering => _discovery != null;
  bool get isBroadcasting => _broadcast != null;

  Future<void> startDiscovery({String serviceType = defaultServiceType}) async {
    if (_discovery != null) {
      log('⚠️ Discovery já está ativo');
      return;
    }

    try {
      _discovery = BonsoirDiscovery(type: serviceType);
      await _discovery!.initialize();

      _discovery!.eventStream!.listen((event) => _handleDiscoveryEvent(event), onError: (error) => log('❌ Erro no discovery: $error'));

      await _discovery!.start();
      log('✅ Discovery iniciado');
    } catch (e) {
      log('❌ Erro ao iniciar discovery: $e');
      _discovery = null;
      rethrow;
    }
  }

  void _handleDiscoveryEvent(BonsoirDiscoveryEvent event) {
    if (event is BonsoirDiscoveryServiceFoundEvent) {
      log('🔍 Serviço encontrado: ${event.service.name}');
      event.service.resolve(_discovery!.serviceResolver);
    } else if (event is BonsoirDiscoveryServiceResolvedEvent) {
      _handleServiceResolved(event);
    } else if (event is BonsoirDiscoveryServiceLostEvent) {
      _handleServiceLost(event);
    }
  }

  void _handleServiceResolved(BonsoirDiscoveryServiceResolvedEvent event) {
    final service = event.service;
    final json = service.toJson();
    final host = json['service.host'];

    if (host == null || host.toString().isEmpty) {
      log('⚠️ Host não encontrado no serviço resolvido');
      return;
    }

    final device = NetworkDevice.fromDiscovery(name: service.name, hostname: host.toString(), port: service.port);

    _devices.removeWhere((d) => d.id == device.id);
    _devices.add(device);

    _devicesController.add(List.unmodifiable(_devices));
    log('✅ Dispositivo resolvido: ${device.name}');
  }

  void _handleServiceLost(BonsoirDiscoveryServiceLostEvent event) {
    _devices.removeWhere((d) => d.name == event.service.name);
    _devicesController.add(List.unmodifiable(_devices));
    log('📴 Serviço perdido: ${event.service.name}');
  }

  Future<void> stopDiscovery() async {
    if (_discovery == null) return;

    try {
      await _discovery!.stop();
      _discovery = null;
      _devices.clear();
      _devicesController.add(List.unmodifiable(_devices));
      log('🛑 Discovery parado');
    } catch (e) {
      log('❌ Erro ao parar discovery: $e');
      rethrow;
    }
  }

  Future<void> startBroadcast({required String name, required int port, String serviceType = defaultServiceType}) async {
    if (_broadcast != null) {
      log('⚠️ Broadcast já está ativo');
      return;
    }

    try {
      final service = BonsoirService(name: name, type: serviceType, port: port);

      _broadcast = BonsoirBroadcast(service: service);
      await _broadcast!.initialize();
      await _broadcast!.start();

      log('✅ Broadcast iniciado: $name na porta $port');
    } catch (e) {
      log('❌ Erro ao iniciar broadcast: $e');
      _broadcast = null;
      rethrow;
    }
  }

  Future<void> stopBroadcast() async {
    if (_broadcast == null) return;

    try {
      await _broadcast!.stop();
      _broadcast = null;
      log('🛑 Broadcast parado');
    } catch (e) {
      log('❌ Erro ao parar broadcast: $e');
      rethrow;
    }
  }

  void clearDevices() {
    _devices.clear();
    _devicesController.add(List.unmodifiable(_devices));
  }

  Future<void> dispose() async {
    await stopDiscovery();
    await stopBroadcast();
    await _devicesController.close();
  }
}
