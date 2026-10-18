/// Memory info. All sizes are in megabytes.
class Memory {
  /// Memory used by the app.
  ///
  /// Android: total PSS of the app process (`Debug.MemoryInfo`).
  /// iOS: app memory footprint (`phys_footprint`).
  final num? appMem;

  /// Total physical memory of the device.
  final num? totalMem;

  /// Free memory of the device.
  ///
  /// Android: `ActivityManager.MemoryInfo.availMem`.
  /// iOS: free pages system-wide (`host_statistics64`). iOS keeps this low on purpose,
  /// use [appAvailableMem] instead.
  final num? freeMem;

  /// Android: system low memory state.
  /// iOS: true when [appAvailableMem] is below 25% of the app memory limit.
  /// Null on iOS simulator.
  final bool? lowMemory;

  /// ONLY iOS.
  /// Memory the app can still allocate before reaching its memory limit
  /// (`os_proc_available_memory`). Null on Android and iOS simulator.
  final num? appAvailableMem;

  /// ONLY Android.
  /// Free memory level at which the system considers memory low
  /// (`ActivityManager.MemoryInfo.threshold`).
  final num? lowMemoryThreshold;

  /// ONLY Android 14+.
  /// RAM size advertised for the device, e.g. 8192 for an "8 GB" device
  /// (`ActivityManager.MemoryInfo.advertisedMem`).
  final num? advertisedMem;

  /// ONLY Android.
  /// Java heap used by the app (`Runtime.totalMemory - Runtime.freeMemory`).
  final num? javaHeapUsedMem;

  /// ONLY Android.
  /// Max Java heap the app can use (`Runtime.maxMemory`).
  final num? javaHeapMaxMem;

  Memory(
    this.appMem,
    this.totalMem,
    this.freeMem,
    this.lowMemory, {
    this.appAvailableMem,
    this.lowMemoryThreshold,
    this.advertisedMem,
    this.javaHeapUsedMem,
    this.javaHeapMaxMem,
  });

  factory Memory.fromMap(Map<String, dynamic> map) => Memory(
        map['usedByApp'],
        map['total'],
        map['free'],
        map['lowMemory'],
        appAvailableMem: map['appAvailable'],
        lowMemoryThreshold: map['lowMemoryThreshold'],
        advertisedMem: map['advertised'],
        javaHeapUsedMem: map['javaHeapUsed'],
        javaHeapMaxMem: map['javaHeapMax'],
      );

  Map<String, dynamic> toMap() => {
        'usedByApp': appMem,
        'total': totalMem,
        'free': freeMem,
        'lowMemory': lowMemory,
        'appAvailable': appAvailableMem,
        'lowMemoryThreshold': lowMemoryThreshold,
        'advertised': advertisedMem,
        'javaHeapUsed': javaHeapUsedMem,
        'javaHeapMax': javaHeapMaxMem,
      };

  @override
  String toString() => 'Memory(${toMap()})';
}
