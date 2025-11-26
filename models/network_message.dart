enum MessageType { ping, text, data, custom }

class NetworkMessage {
  final MessageType type;
  final String content;
  final String? senderId;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  NetworkMessage({required this.type, required this.content, this.senderId, DateTime? timestamp, this.metadata}) : timestamp = timestamp ?? DateTime.now();

  factory NetworkMessage.ping(String message, {String? senderId}) {
    return NetworkMessage(type: MessageType.ping, content: message, senderId: senderId);
  }

  factory NetworkMessage.text(String message, {String? senderId}) {
    return NetworkMessage(type: MessageType.text, content: message, senderId: senderId);
  }

  factory NetworkMessage.data(String data, {String? senderId, Map<String, dynamic>? metadata}) {
    return NetworkMessage(type: MessageType.data, content: data, senderId: senderId, metadata: metadata);
  }

  factory NetworkMessage.custom(String content, {String? senderId, Map<String, dynamic>? metadata}) {
    return NetworkMessage(type: MessageType.custom, content: content, senderId: senderId, metadata: metadata);
  }

  factory NetworkMessage.fromRaw(String raw) {
    if (raw.startsWith('PING:')) {
      return NetworkMessage.ping(raw.replaceFirst('PING:', '').trim());
    } else if (raw.startsWith('TEXT:')) {
      return NetworkMessage.text(raw.replaceFirst('TEXT:', '').trim());
    } else if (raw.startsWith('DATA:')) {
      return NetworkMessage.data(raw.replaceFirst('DATA:', '').trim());
    } else {
      return NetworkMessage.custom(raw);
    }
  }

  String toRaw() {
    switch (type) {
      case MessageType.ping:
        return 'PING:$content';
      case MessageType.text:
        return 'TEXT:$content';
      case MessageType.data:
        return 'DATA:$content';
      case MessageType.custom:
        return content;
    }
  }

  @override
  String toString() => 'NetworkMessage(type: $type, content: $content, senderId: $senderId)';
}
