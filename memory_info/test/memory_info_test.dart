import 'package:flutter_test/flutter_test.dart';
import 'package:memory_info/memory_info.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class FakeMemoryInfoPlatform extends MemoryInfoPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<Memory> memoryInfo() async =>
      Memory(100, 4096, 1024, false, appAvailableMem: 900);

  @override
  Future<DiskSpace> diskSpace() async => DiskSpace(10, 100);

  @override
  Stream<MemoryPressureEvent> get onMemoryPressure =>
      Stream.value(MemoryPressureEvent(MemoryPressureLevel.critical));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    MemoryInfoPlatform.instance = FakeMemoryInfoPlatform();
  });

  test('memoryInfo comes from platform', () async {
    final memory = await MemoryInfoPlugin().memoryInfo;
    expect(memory.appMem, 100);
    expect(memory.appAvailableMem, 900);
  });

  test('diskSpace comes from platform', () async {
    final disk = await MemoryInfoPlugin().diskSpace;
    expect(disk.usedSpace, 90);
  });

  test('onMemoryPressure comes from platform', () async {
    final event = await MemoryInfoPlugin().onMemoryPressure.first;
    expect(event.level, MemoryPressureLevel.critical);
  });
}
