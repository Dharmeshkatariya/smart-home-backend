import 'package:flutter/material.dart';
import 'package:smart_home_v2/devices/device_status.dart';
import 'package:smart_home_v2/devices/models/device_model.dart';
import 'package:smart_home_v2/devices/power_state.dart';
import 'package:smart_home_v2/devices/services/device_service.dart';
import 'package:smart_home_v2/devices/services/ha_websocket_service.dart';

class DeviceProvider extends ChangeNotifier {
  final DeviceService _service;
  HaWebSocketService? _ws;
  bool _useRealWebSocket = true;

  DeviceProvider(this._service);

  void initWebSocket() {
    if (_useRealWebSocket) {
      // Create WebSocket service first
      _ws = HaWebSocketService(_handleWebSocketUpdate);

      // Use null-aware operator to safely call connect
      _ws?.connect();
      print('🔌 Real WebSocket initialized');
    } else {
      print('⚠️ WebSocket disabled');
    }
  }

  void _handleWebSocketUpdate(String entityId, String newState) {
    print('📱 WebSocket update received: $entityId -> $newState');

    // Find and update device
    final deviceIndex = _devices.indexWhere((d) => d.id == entityId);

    if (deviceIndex != -1) {
      final device = _devices[deviceIndex];
      final updatedDevice = device.copyWith(
          powerState: newState == 'on' ? PowerState.on : PowerState.off
      );

      _devices[deviceIndex] = updatedDevice;
      print('✅ Device updated: ${device.name} is now $newState');
      notifyListeners();
    } else {
      print('⚠️ Device not found: $entityId');
    }
  }

  final List<DeviceModel> _devices = [];
  List<DeviceModel> get devices => _devices;
  DeviceStatus _status = DeviceStatus.idle;
  DeviceStatus get status => _status;

  final Map<String, DeviceStatus> _deviceStatus = {};

  DeviceStatus getStatus(String id) {
    return _deviceStatus[id] ?? DeviceStatus.idle;
  }

  Future<void> fetchDevices() async {
    _status = DeviceStatus.loading;
    notifyListeners();

    try {
      final devices = await _service.fetchDevices();
      _devices.clear();
      _devices.addAll(devices);
      _status = DeviceStatus.idle;
      print('✅ Fetched ${devices.length} devices');

      // After fetching devices, connect WebSocket if not already connected
      if (_ws == null) {
        initWebSocket();
      }
    } catch (e) {
      print('❌ Error fetching devices: $e');
      _status = DeviceStatus.error;
    }

    notifyListeners();
  }

  Future<void> toggleDevice(String id) async {
    final device = _devices.firstWhere((d) => d.id == id);
    final isCurrentlyOn = device.powerState == PowerState.on;

    _deviceStatus[id] = DeviceStatus.updating;
    notifyListeners();

    try {
      await _service.toggleDevice(id, isCurrentlyOn);
      _deviceStatus[id] = DeviceStatus.idle;
      print('✅ Device toggled: $id');
    } catch (e) {
      print('❌ Error toggling device: $e');
      _deviceStatus[id] = DeviceStatus.error;
    }
    notifyListeners();
  }

  void clearDevices() {
    _devices.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _ws?.disconnect();
    super.dispose();
  }
}