import Foundation
import os

/// Memory and disk values in megabytes. Nil means the system call failed.
enum MemoryInfo {
    private static let bytesInMb = 1024.0 * 1024.0

    /// `mach_host_self()` returns a new send right on every call, it must be released.
    private static func withHostPort<T>(_ body: (host_t) -> T) -> T {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        return body(host)
    }

    /// Size of physical memory on this device.
    static func physicalMemory() -> Double {
        return Double(ProcessInfo.processInfo.physicalMemory) / bytesInMb
    }

    /// Free pages system-wide (`host_statistics64`).
    ///
    /// Relevant: https://opensource.apple.com/source/xnu/xnu-3789.51.2/osfmk/mach/vm_statistics.h.auto.html
    static func freeMemory() -> Double? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withHostPort { host in
            withUnsafeMutablePointer(to: &stats) {
                $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                    host_statistics64(host, HOST_VM_INFO64, $0, &count)
                }
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return Double(stats.free_count) * Double(vm_kernel_page_size) / bytesInMb
    }

    /// App memory footprint (`phys_footprint`), the value iOS checks against the app memory limit.
    static func memoryUsedByApp() -> Double? {
        let TASK_VM_INFO_COUNT = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let TASK_VM_INFO_REV1_COUNT = mach_msg_type_number_t(MemoryLayout.offset(of: \task_vm_info_data_t.min_address)! / MemoryLayout<integer_t>.size)
        var info = task_vm_info_data_t()
        var count = TASK_VM_INFO_COUNT
        let kr = withUnsafeMutablePointer(to: &info) { infoPtr in
            infoPtr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard
            kr == KERN_SUCCESS,
            count >= TASK_VM_INFO_REV1_COUNT
        else { return nil }

        return Double(info.phys_footprint) / bytesInMb
    }

    /// Memory the app can still allocate before reaching its limit.
    ///
    /// - Returns: nil when there is no limit (e.g. simulator)
    static func appAvailableMemory() -> Double? {
        let available = os_proc_available_memory()
        guard available > 0 else { return nil }
        return Double(available) / bytesInMb
    }

    private static func volumeValues() -> URLResourceValues? {
        return try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
        ])
    }

    static func diskTotalSpace() -> Double? {
        guard let total = volumeValues()?.volumeTotalCapacity else { return nil }
        return Double(total) / bytesInMb
    }

    /*
     Total available capacity in bytes for "Important" resources, including space expected to be cleared by purging non-essential and cached resources. "Important" means something that the user or application clearly expects to be present on the local system, but is ultimately replaceable. This would include items that the user has explicitly requested via the UI, and resources that an application requires in order to provide functionality.
     Examples: A video that the user has explicitly requested to watch but has not yet finished watching or an audio file that the user has requested to download.
     This value should not be used in determining if there is room for an irreplaceable resource. In the case of irreplaceable resources, always attempt to save the resource regardless of available capacity and handle failure as gracefully as possible.
     */
    static func diskFreeSpace() -> Double? {
        guard let free = volumeValues()?.volumeAvailableCapacityForImportantUsage else { return nil }
        return Double(free) / bytesInMb
    }
}
