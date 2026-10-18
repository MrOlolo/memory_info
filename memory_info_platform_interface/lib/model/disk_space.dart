/// Disk space info. All sizes are in megabytes.
class DiskSpace {
  /// Space available for new data, including space the system can free
  /// by purging caches.
  ///
  /// Android 8+: `StorageManager.getAllocatableBytes`, older: `StatFs`.
  /// iOS: `volumeAvailableCapacityForImportantUsage`.
  final num? freeSpace;

  /// Total space of the data volume.
  final num? totalSpace;

  DiskSpace(this.freeSpace, this.totalSpace);

  /// [totalSpace] - [freeSpace], or null if any of them is unknown.
  num? get usedSpace {
    final total = totalSpace;
    final free = freeSpace;
    if (total == null || free == null) return null;
    return total - free;
  }

  factory DiskSpace.fromMap(Map<String, dynamic> map) =>
      DiskSpace(map['diskFreeSpace'], map['diskTotalSpace']);

  Map<String, dynamic> toMap() => {
        'diskFreeSpace': freeSpace,
        'diskTotalSpace': totalSpace,
      };

  @override
  String toString() => 'DiskSpace(${toMap()})';
}
