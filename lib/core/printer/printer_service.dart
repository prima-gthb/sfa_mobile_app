import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class PrinterDevice {
  const PrinterDevice({required this.name, required this.macAddress});

  final String name;
  final String macAddress;
}

abstract class PrinterService {
  Future<bool> get bluetoothEnabled;
  Future<bool> get permissionGranted;
  Future<bool> get connectionStatus;
  Future<List<PrinterDevice>> pairedDevices();
  Future<bool> connect(String macAddress);
  Future<bool> writeBytes(List<int> bytes);
  Future<bool> disconnect();
}

class BluetoothPrinterService implements PrinterService {
  @override
  Future<bool> get bluetoothEnabled => PrintBluetoothThermal.bluetoothEnabled;

  @override
  Future<bool> get permissionGranted => PrintBluetoothThermal.isPermissionBluetoothGranted;

  @override
  Future<bool> get connectionStatus => PrintBluetoothThermal.connectionStatus;

  @override
  Future<List<PrinterDevice>> pairedDevices() async {
    final devices = await PrintBluetoothThermal.pairedBluetooths;
    return devices
        .map(
          (device) => PrinterDevice(
            name: device.name.isEmpty ? device.macAdress : device.name,
            macAddress: device.macAdress,
          ),
        )
        .toList();
  }

  @override
  Future<bool> connect(String macAddress) =>
      PrintBluetoothThermal.connect(macPrinterAddress: macAddress);

  @override
  Future<bool> writeBytes(List<int> bytes) => PrintBluetoothThermal.writeBytes(bytes);

  @override
  Future<bool> disconnect() => PrintBluetoothThermal.disconnect;
}

final printerServiceProvider = Provider<PrinterService>((ref) {
  return BluetoothPrinterService();
});
