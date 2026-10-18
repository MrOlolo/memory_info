import 'package:flutter/services.dart';
import 'package:memory_info_platform_interface/memory_info_platform_interface.dart';
import 'package:meta/meta.dart';

class MethodChannelMemoryInfo extends MemoryInfoPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  MethodChannel channel = MethodChannel('github.com/MrOlolo/memory_info');

  /// The event channel used to receive memory pressure events.
  @visibleForTesting
  EventChannel pressureChannel =
      EventChannel('github.com/MrOlolo/memory_info/pressure');

  Stream<MemoryPressureEvent>? _onMemoryPressure;

  @override
  Future<DiskSpace> diskSpace() async {
    return DiskSpace.fromMap(
      await channel.invokeMapMethod<String, dynamic>('getDiskSpace') ?? {},
    );
  }

  @override
  Future<Memory> memoryInfo() async {
    return Memory.fromMap(
      await channel.invokeMapMethod<String, dynamic>('getMemoryInfo') ?? {},
    );
  }

  @override
  Stream<MemoryPressureEvent> get onMemoryPressure =>
      _onMemoryPressure ??= pressureChannel.receiveBroadcastStream().map(
            (event) => MemoryPressureEvent.fromMap(
              Map<String, dynamic>.from(event as Map),
            ),
          );
}
