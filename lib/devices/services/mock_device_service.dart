import 'package:smart_home_v2/devices/models/device_model.dart';
import 'package:smart_home_v2/devices/power_state.dart';
import 'package:smart_home_v2/devices/services/device_service.dart';

class MockDeviceService implements DeviceService {
  List<DeviceModel> _devices = [
    DeviceModel(
      id: 'switch.living_room',
      name: 'Living Room Light',
      powerState: PowerState.off,
      type: 'switch',
    ),
    DeviceModel(
      id: 'switch.bedroom',
      name: 'Bedroom Light',
      powerState: PowerState.off,
      type: 'switch',
    ),
    DeviceModel(
      id: 'switch.kitchen',
      name: 'Kitchen Light',
      powerState: PowerState.off,
      type: 'switch',
    ),
    DeviceModel(
      id: 'fan.ceiling',
      name: 'Ceiling Fan',
      powerState: PowerState.off,
      type: 'fan',
    ),
    DeviceModel(
      id: 'switch.tv',
      name: 'TV',
      powerState: PowerState.off,
      type: 'switch',
    ),
  ];

  @override
  Future<List<DeviceModel>> fetchDevices() async {
    // Simulate network delay
    await Future.delayed(Duration(seconds: 1));
    print('✅ Mock: Fetched ${_devices.length} devices');
    return _devices;
  }

  @override
  Future<void> toggleDevice(String id, bool isCurrentlyOn) async {
    // Simulate network delay
    await Future.delayed(Duration(milliseconds: 500));

    final index = _devices.indexWhere((d) => d.id == id);
    if (index != -1) {
      _devices[index] = _devices[index].copyWith(
          powerState: isCurrentlyOn ? PowerState.off : PowerState.on
      );
      print('✅ Mock: Toggled ${_devices[index].name} -> ${_devices[index].powerState}');
    }
  }
}