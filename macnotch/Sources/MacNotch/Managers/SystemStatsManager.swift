import Foundation
import Combine
import Darwin

struct SystemStatsSnapshot {
    var cpuUsagePercent: Double = 0
    var memoryUsedGB: Double = 0
    var memoryTotalGB: Double = 0
    var storageFreeGB: Double = 0
    var storageTotalGB: Double = 0
}

/// CPU and memory come from the public Mach host_statistics API — the same
/// mechanism Activity Monitor is built on. Storage comes from the public
/// URLResourceValues volume-capacity keys.
final class SystemStatsManager: ObservableObject {
    @Published var snapshot = SystemStatsSnapshot()

    private var timer: Timer?
    private var previousCPUTicks: host_cpu_load_info?

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        snapshot.cpuUsagePercent = readCPUUsage()
        let (used, total) = readMemory()
        snapshot.memoryUsedGB = used
        snapshot.memoryTotalGB = total
        let (free, totalStorage) = readStorage()
        snapshot.storageFreeGB = free
        snapshot.storageTotalGB = totalStorage
    }

    private func readCPUUsage() -> Double {
        var cpuInfo = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &cpuInfo) { pointer -> kern_return_t in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPointer in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, reboundPointer, &count)
            }
        }
        guard result == KERN_SUCCESS else { return snapshot.cpuUsagePercent }

        defer { previousCPUTicks = cpuInfo }
        guard let previous = previousCPUTicks else { return snapshot.cpuUsagePercent }

        let userDiff = Double(cpuInfo.cpu_ticks.0 - previous.cpu_ticks.0)
        let systemDiff = Double(cpuInfo.cpu_ticks.1 - previous.cpu_ticks.1)
        let idleDiff = Double(cpuInfo.cpu_ticks.2 - previous.cpu_ticks.2)
        let niceDiff = Double(cpuInfo.cpu_ticks.3 - previous.cpu_ticks.3)
        let totalDiff = userDiff + systemDiff + idleDiff + niceDiff
        guard totalDiff > 0 else { return snapshot.cpuUsagePercent }

        return ((userDiff + systemDiff + niceDiff) / totalDiff) * 100
    }

    private func readMemory() -> (used: Double, total: Double) {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) { pointer -> kern_return_t in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPointer in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, reboundPointer, &count)
            }
        }
        guard result == KERN_SUCCESS else { return (0, 0) }

        let pageSize = Double(vm_kernel_page_size)
        let used = Double(stats.active_count + stats.wire_count + stats.compressor_page_count) * pageSize
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let gb = 1024.0 * 1024.0 * 1024.0
        return (used / gb, totalBytes / gb)
    }

    private func readStorage() -> (free: Double, total: Double) {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        guard let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) else {
            return (0, 0)
        }
        let gb = 1024.0 * 1024.0 * 1024.0
        let free = Double(values.volumeAvailableCapacityForImportantUsage ?? 0) / gb
        let total = Double(values.volumeTotalCapacity ?? 0) / gb
        return (free, total)
    }
}
