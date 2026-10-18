/// Memory pressure level reported by the system.
enum MemoryPressureLevel {
  /// Memory is getting low, release what you can.
  ///
  /// Android: `TRIM_MEMORY_RUNNING_MODERATE`, `TRIM_MEMORY_RUNNING_LOW`.
  /// iOS: `UIApplication.didReceiveMemoryWarningNotification`.
  warning,

  /// Memory is critically low, the app may be killed soon.
  ///
  /// Android: `TRIM_MEMORY_RUNNING_CRITICAL`, `onLowMemory`.
  /// iOS: critical memory pressure (`DispatchSource.makeMemoryPressureSource`).
  critical,

  /// ONLY Android.
  /// App is in background or its UI is hidden, good time to release UI resources.
  ///
  /// `TRIM_MEMORY_UI_HIDDEN`, `TRIM_MEMORY_BACKGROUND`, `TRIM_MEMORY_MODERATE`,
  /// `TRIM_MEMORY_COMPLETE`.
  background,
}

/// Memory pressure event.
class MemoryPressureEvent {
  final MemoryPressureLevel level;

  /// ONLY Android.
  /// Raw `ComponentCallbacks2` trim level, null for `onLowMemory`.
  final int? androidTrimLevel;

  MemoryPressureEvent(this.level, {this.androidTrimLevel});

  factory MemoryPressureEvent.fromMap(Map<String, dynamic> map) =>
      MemoryPressureEvent(
        MemoryPressureLevel.values.firstWhere(
          (level) => level.name == map['level'],
          orElse: () => MemoryPressureLevel.warning,
        ),
        androidTrimLevel: map['androidTrimLevel'],
      );

  Map<String, dynamic> toMap() => {
        'level': level.name,
        'androidTrimLevel': androidTrimLevel,
      };

  @override
  String toString() => 'MemoryPressureEvent(${toMap()})';
}
