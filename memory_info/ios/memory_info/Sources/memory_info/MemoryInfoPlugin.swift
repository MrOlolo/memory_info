import Flutter
import UIKit

public class MemoryInfoPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    private var memoryWarningObserver: NSObjectProtocol?
    private var memoryPressureSource: DispatchSourceMemoryPressure?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "github.com/MrOlolo/memory_info", binaryMessenger: registrar.messenger())
        let pressureChannel = FlutterEventChannel(name: "github.com/MrOlolo/memory_info/pressure", binaryMessenger: registrar.messenger())
        let instance = MemoryInfoPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
        pressureChannel.setStreamHandler(instance)
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        stopListening()
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getDiskSpace":
            result(["diskFreeSpace": orNull(MemoryInfo.diskFreeSpace()),
                    "diskTotalSpace": orNull(MemoryInfo.diskTotalSpace())])
        case "getMemoryInfo":
            let usedByApp = MemoryInfo.memoryUsedByApp()
            let appAvailable = MemoryInfo.appAvailableMemory()
            var lowMemory: Bool?
            if let usedByApp = usedByApp, let appAvailable = appAvailable {
                // iOS sends memory warnings with about 20-25% of the app memory limit left
                lowMemory = appAvailable < (usedByApp + appAvailable) * 0.25
            }
            result(["usedByApp": orNull(usedByApp),
                    "total": MemoryInfo.physicalMemory(),
                    "free": orNull(MemoryInfo.freeMemory()),
                    "appAvailable": orNull(appAvailable),
                    "lowMemory": orNull(lowMemory)])
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        stopListening()
        eventSink = events
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.sendPressure("warning")
        }
        let source = DispatchSource.makeMemoryPressureSource(eventMask: .critical, queue: .main)
        source.setEventHandler { [weak self] in
            self?.sendPressure("critical")
        }
        source.resume()
        memoryPressureSource = source
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        stopListening()
        return nil
    }

    private func sendPressure(_ level: String) {
        eventSink?(["level": level, "androidTrimLevel": NSNull()])
    }

    private func stopListening() {
        if let observer = memoryWarningObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        memoryWarningObserver = nil
        memoryPressureSource?.cancel()
        memoryPressureSource = nil
        eventSink = nil
    }

    private func orNull<T>(_ value: T?) -> Any {
        return value.map { $0 as Any } ?? NSNull()
    }
}
