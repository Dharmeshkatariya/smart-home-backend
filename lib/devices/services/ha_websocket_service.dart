import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:smart_home_v2/core/config/ha_config.dart';
import 'dart:convert';
import 'dart:async';

class HaWebSocketService {
  final Function(String, String) onDeviceUpdate;
  WebSocketChannel? _channel;
  bool _isConnected = false;
  int _messageId = 1;
  Timer? _reconnectTimer;

  HaWebSocketService(this.onDeviceUpdate);

  void connect() {
    if (_isConnected) {
      print('⚠️ WebSocket already connected');
      return;
    }

    try {
      final socketUrl = HaConfig.socketUrl;
      print('🔌 Connecting to WebSocket: $socketUrl');

      _channel = WebSocketChannel.connect(
        Uri.parse(socketUrl),
      );

      _channel!.stream.listen(
            (message) {
          _handleMessage(message);
        },
        onError: (error) {
          print('❌ WebSocket error: $error');
          _isConnected = false;
          _attemptReconnection();
        },
        onDone: () {
          print('🔌 WebSocket connection closed');
          _isConnected = false;
          _attemptReconnection();
        },
      );

      _isConnected = true;
      print('✅ WebSocket connected successfully');
    } catch (e) {
      print('❌ Failed to connect WebSocket: $e');
      _attemptReconnection();
    }
  }

  void _handleMessage(String message) {
    print('📨 Raw WebSocket message: $message');

    try {
      final data = jsonDecode(message);

      switch (data['type']) {
        case 'auth_required':
          print('🔐 Auth required, sending token...');
          sendAuth();
          break;

        case 'auth_ok':
          print('✅ Authentication successful!');
          subscribeToEvents();
          break;

        case 'auth_invalid':
          print('❌ Authentication failed: ${data['message']}');
          print('💡 Check your HA token in ha_config.dart');
          break;

        case 'event':
          _handleEvent(data['event']);
          break;

        default:
          print('📦 Unknown message type: ${data['type']}');
      }
    } catch (e) {
      print('❌ Error parsing message: $e');
    }
  }

  void _handleEvent(Map<String, dynamic> event) {
    if (event['event_type'] == 'state_changed') {
      final entityId = event['data']['entity_id'];
      final newStateObj = event['data']['new_state'];

      if (newStateObj != null && newStateObj['state'] != null) {
        final state = newStateObj['state'];

        // Listen to all devices (not just switches)
        print('🔄 Device changed: $entityId -> $state');
        onDeviceUpdate(entityId, state);
      }
    }
  }

  void sendAuth() {
    if (_channel == null) {
      print('❌ Cannot send auth: channel is null');
      return;
    }

    final message = {
      'type': 'auth',
      'access_token': HaConfig.token
    };

    _channel!.sink.add(jsonEncode(message));
    print('🔐 Auth message sent');
  }

  void subscribeToEvents() {
    if (_channel == null) {
      print('❌ Cannot subscribe: channel is null');
      return;
    }

    final message = {
      'id': _messageId++,
      'type': 'subscribe_events',
    };

    _channel!.sink.add(jsonEncode(message));
    print('📡 Subscribed to all events');
  }

  void subscribeToSpecificEvents(List<String> eventTypes) {
    if (_channel == null) return;

    final message = {
      'id': _messageId++,
      'type': 'subscribe_events',
      'event_type': 'state_changed'
    };

    _channel!.sink.add(jsonEncode(message));
    print('📡 Subscribed to state_changed events');
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
    print('🔌 WebSocket disconnected');
  }

  void _attemptReconnection() {
    if (_reconnectTimer != null && _reconnectTimer!.isActive) return;

    print('🔄 Attempting to reconnect in 5 seconds...');
    _reconnectTimer = Timer(Duration(seconds: 5), () {
      if (!_isConnected) {
        print('🔄 Reconnecting...');
        connect();
      }
    });
  }

  bool get isConnected => _isConnected;
}