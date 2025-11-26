enum DeviceType { host, client, discovered }

class NetworkDevice {
  final String id;
  final String name;
  final String hostname;
  final String displayAddress;
  final int port;
  final DeviceType type;
  final DateTime discoveredAt;

  NetworkDevice({required this.id, required this.name, required this.hostname, required this.displayAddress, required this.port, required this.type, DateTime? discoveredAt}) : discoveredAt = discoveredAt ?? DateTime.now();

  factory NetworkDevice.fromDiscovery({required String name, required String hostname, required int port}) {
    return NetworkDevice(id: '$hostname:$port', name: name, hostname: hostname, displayAddress: hostname.replaceAll('.local.', ''), port: port, type: DeviceType.discovered);
  }

  NetworkDevice copyWith({String? id, String? name, String? hostname, String? displayAddress, int? port, DeviceType? type, DateTime? discoveredAt}) {
    return NetworkDevice(id: id ?? this.id, name: name ?? this.name, hostname: hostname ?? this.hostname, displayAddress: displayAddress ?? this.displayAddress, port: port ?? this.port, type: type ?? this.type, discoveredAt: discoveredAt ?? this.discoveredAt);
  }

  @override
  bool operator ==(Object other) => identical(this, other) || other is NetworkDevice && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'NetworkDevice(id: $id, name: $name, type: $type)';
}
