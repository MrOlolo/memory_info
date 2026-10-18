import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_info_platform_interface/memory_info_platform_interface.dart';
import 'package:memory_info_platform_interface/method_channel/method_channel_memory_info.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Memory', () {
    test('fromMap reads all fields', () {
      final memory = Memory.fromMap({
        'usedByApp': 150.5,
        'total': 8192.0,
        'free': 2048.0,
        'lowMemory': false,
        'appAvailable': 1500.0,
        'lowMemoryThreshold': 512.0,
        'advertised': 8192.0,
        'javaHeapUsed': 12.0,
        'javaHeapMax': 256.0,
      });

      expect(memory.appMem, 150.5);
      expect(memory.totalMem, 8192.0);
      expect(memory.freeMem, 2048.0);
      expect(memory.lowMemory, false);
      expect(memory.appAvailableMem, 1500.0);
      expect(memory.lowMemoryThreshold, 512.0);
      expect(memory.advertisedMem, 8192.0);
      expect(memory.javaHeapUsedMem, 12.0);
      expect(memory.javaHeapMaxMem, 256.0);
    });

    test('toMap round trips', () {
      final map = {
        'usedByApp': 1,
        'total': 2,
        'free': 3,
        'lowMemory': true,
        'appAvailable': 4,
        'lowMemoryThreshold': 5,
        'advertised': 6,
        'javaHeapUsed': 7,
        'javaHeapMax': 8,
      };
      expect(Memory.fromMap(map).toMap(), map);
    });

    test('missing fields are null', () {
      final memory = Memory.fromMap({});
      expect(memory.toMap().values, everyElement(isNull));
    });
  });

  group('DiskSpace', () {
    test('usedSpace is total minus free', () {
      expect(DiskSpace(30, 100).usedSpace, 70);
    });

    test('usedSpace is null when a value is unknown', () {
      expect(DiskSpace(null, 100).usedSpace, isNull);
      expect(DiskSpace(30, null).usedSpace, isNull);
    });
  });

  group('MemoryPressureEvent', () {
    test('fromMap reads level and trim level', () {
      final event = MemoryPressureEvent.fromMap(
          {'level': 'critical', 'androidTrimLevel': 15});
      expect(event.level, MemoryPressureLevel.critical);
      expect(event.androidTrimLevel, 15);
    });

    test('unknown level falls back to warning', () {
      final event = MemoryPressureEvent.fromMap({'level': 'unknown'});
      expect(event.level, MemoryPressureLevel.warning);
      expect(event.androidTrimLevel, isNull);
    });
  });

  group('MethodChannelMemoryInfo', () {
    final platform = MethodChannelMemoryInfo();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() {
      messenger.setMockMethodCallHandler(platform.channel, null);
      messenger.setMockStreamHandler(platform.pressureChannel, null);
    });

    test('memoryInfo parses platform reply', () async {
      messenger.setMockMethodCallHandler(platform.channel, (call) async {
        expect(call.method, 'getMemoryInfo');
        return {'usedByApp': 100.0, 'total': 4096.0, 'free': 1024.0};
      });

      final memory = await platform.memoryInfo();
      expect(memory.appMem, 100.0);
      expect(memory.totalMem, 4096.0);
      expect(memory.freeMem, 1024.0);
    });

    test('diskSpace parses platform reply', () async {
      messenger.setMockMethodCallHandler(platform.channel, (call) async {
        expect(call.method, 'getDiskSpace');
        return {'diskFreeSpace': 10.0, 'diskTotalSpace': 100.0};
      });

      final disk = await platform.diskSpace();
      expect(disk.freeSpace, 10.0);
      expect(disk.totalSpace, 100.0);
      expect(disk.usedSpace, 90.0);
    });

    test('null reply gives empty values instead of throwing', () async {
      messenger.setMockMethodCallHandler(platform.channel, (call) async => null);

      expect((await platform.memoryInfo()).appMem, isNull);
      expect((await platform.diskSpace()).freeSpace, isNull);
    });

    test('platform error is passed through', () async {
      messenger.setMockMethodCallHandler(platform.channel, (call) async {
        throw PlatformException(code: 'NO_CONTEXT');
      });

      expect(platform.memoryInfo(), throwsA(isA<PlatformException>()));
    });

    test('onMemoryPressure emits events', () async {
      messenger.setMockStreamHandler(
        platform.pressureChannel,
        MockStreamHandler.inline(onListen: (arguments, events) {
          events.success({'level': 'warning', 'androidTrimLevel': 10});
          events.success({'level': 'critical', 'androidTrimLevel': null});
          events.endOfStream();
        }),
      );

      final events = await platform.onMemoryPressure.toList();
      expect(events.map((e) => e.level), [
        MemoryPressureLevel.warning,
        MemoryPressureLevel.critical,
      ]);
      expect(events.first.androidTrimLevel, 10);
    });
  });
}
