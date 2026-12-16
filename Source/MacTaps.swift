import Foundation
import IOKit.hid
import simd

enum MacTapAction: Int, CaseIterable {
    case off, repeatSelection, whip, cheer

    var title: String {
        switch self {
        case .off: return "Off"
        case .repeatSelection: return "Repeat selected action"
        case .whip: return "Whip"
        case .cheer: return "Cheer"
        }
    }
}

final class TapDetector {
    private var lastRotation = -Double.infinity
    private var twist = -Double.infinity
    private var impulse = -Double.infinity
    private var rotatingSince: Double?
    private var lastSample = -Double.infinity
    private var previous = SIMD3<Double>.zero
    private var quietUntil = 0.0
    private let sensitive: Bool
    var ready: Bool { lastSample.isFinite && lastRotation.isFinite }

    init(sensitive: Bool) { self.sensitive = sensitive }

    // A brief jolt can rotate the case. Sustained rotation indicates the Mac is moving.
    func rotation(_ degreesPerSecond: SIMD3<Double>, at now: Double) {
        if now - lastRotation > 0.1 { rotatingSince = nil }
        lastRotation = now
        let speed = simd_length(degreesPerSecond)
        if speed >= (sensitive ? 1 : 2.5) { twist = now }
        if speed < 8 {
            rotatingSince = nil
        } else if let rotatingSince {
            if now - rotatingSince >= 0.025 { quietUntil = max(quietUntil, now + 0.25) }
        } else {
            rotatingSince = now
        }
    }

    func acceleration(_ g: SIMD3<Double>, at now: Double) -> Bool {
        defer {
            previous = g
            lastSample = now
        }
        // Establish a fresh baseline on startup or after a gap in either stream.
        if now - lastSample > 0.1 || now - lastRotation > 0.1 {
            quietUntil = max(quietUntil, now + 0.25)
            return false
        }
        guard now >= quietUntil else { return false }
        let change = simd_distance(g, previous)
        if change >= (sensitive ? 0.009 : 0.014) { impulse = now }
        // A light tap needs a matching gyro spike. The sensors can report in either order.
        let paired = now - impulse < 0.035 && now - twist < 0.035
        guard paired || change >= (sensitive ? 0.025 : 0.045) else { return false }
        quietUntil = now + 0.55
        return true
    }
}

// Keep the report buffers and detector on one serial queue. Only actions and
// availability changes cross to the main thread.
final class MacTaps {
    private let queue = DispatchQueue(label: "app.codexwhip.motion")
    private var sensors = [MotionSensor]()

    init?(sensitive: Bool, onTap: @escaping () -> Void, unavailable: @escaping () -> Void) {
        let detector = TapDetector(sensitive: sensitive)
        guard let gyro = MotionSensor(usage: 9, queue: queue, receive: detector.rotation),
            let accel = MotionSensor(usage: 3, queue: queue, receive: { [weak self] vector, time in
            if detector.acceleration(vector, at: time) {
                DispatchQueue.main.async { [weak self] in
                    if self != nil && ProcessInfo.processInfo.systemUptime - time < 0.2 { onTap() }
                }
            }
        }) else { return nil }
        sensors = [gyro, accel]
        // Some systems allow opening the devices but never send reports.
        queue.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard !detector.ready else { return }
            DispatchQueue.main.async { [weak self] in
                if self != nil { unavailable() }
            }
        }
    }
}

private final class MotionSensor {
    private let device: IOHIDDevice
    private let driver: io_service_t
    private let requestedInterval: Bool
    private static let interval = 5_000 // microseconds

    private final class Input {
        let bytes = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
        let receive: (SIMD3<Double>, Double) -> Void

        init(_ receive: @escaping (SIMD3<Double>, Double) -> Void) { self.receive = receive }
        deinit { bytes.deallocate() }
    }

    init?(usage: Int, queue: DispatchQueue, receive: @escaping (SIMD3<Double>, Double) -> Void) {
        guard let service = Self.service("AppleSPUHIDDevice", usage: usage) else { return nil }
        defer { IOObjectRelease(service) }
        guard let device = IOHIDDeviceCreate(kCFAllocatorDefault, service),
            IOHIDDeviceOpen(device, 0) == kIOReturnSuccess
        else { return nil }
        guard let driver = Self.service("AppleSPUHIDDriver", usage: usage) else {
            IOHIDDeviceClose(device, 0)
            return nil
        }
        self.device = device
        self.driver = driver
        // Leave an existing client's reporting interval alone.
        requestedInterval = Self.interval(of: driver) == 0
            && Self.setInterval(Self.interval, on: driver)
        let input = Input(receive)
        IOHIDDeviceSetDispatchQueue(device, queue)
        IOHIDDeviceRegisterInputReportCallback(
            device, input.bytes, 64,
            { context, result, _, _, _, bytes, length in
                guard let context, result == kIOReturnSuccess,
                    let vector = MacTaps.vector(in: UnsafeRawBufferPointer(start: bytes, count: length))
                else { return }
                let input = Unmanaged<Input>.fromOpaque(context).takeUnretainedValue()
                input.receive(vector, ProcessInfo.processInfo.systemUptime)
            }, Unmanaged.passUnretained(input).toOpaque())
        // IOKit can still have callbacks in flight until the cancel handler runs.
        IOHIDDeviceSetCancelHandler(device) { withExtendedLifetime(input) {} }
        IOHIDDeviceActivate(device)
    }

    deinit {
        IOHIDDeviceCancel(device)
        IOHIDDeviceClose(device, 0)
        // Some SPU drivers keep advertising zero while reports are flowing.
        if requestedInterval, let current = Self.interval(of: driver), current == 0 || current == Self.interval {
            _ = Self.setInterval(0, on: driver)
        }
        IOObjectRelease(driver)
    }

    private static func service(_ name: String, usage: Int) -> io_service_t? {
        guard let match = IOServiceMatching(name) as NSMutableDictionary? else { return nil }
        match[kIOPropertyMatchKey] = ["PrimaryUsagePage": 0xff00, "PrimaryUsage": usage]
        let service = IOServiceGetMatchingService(kIOMainPortDefault, match)
        return service == 0 ? nil : service
    }

    private static func interval(of driver: io_service_t) -> Int? {
        IORegistryEntryCreateCFProperty(driver, "ReportInterval" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Int
    }

    private static func setInterval(_ value: Int, on driver: io_service_t) -> Bool {
        IORegistryEntrySetCFProperty(driver, "ReportInterval" as CFString, NSNumber(value: value))
            == kIOReturnSuccess
    }
}

extension MacTaps {
    // Apple SPU motion reports contain three unaligned, little-endian Q16.16 axes.
    static func vector(in bytes: UnsafeRawBufferPointer) -> SIMD3<Double>? {
        guard bytes.count == 22 else { return nil }
        func axis(_ offset: Int) -> Double {
            let raw = bytes.loadUnaligned(fromByteOffset: offset, as: Int32.self)
            return Double(Int32(littleEndian: raw)) / 65536
        }
        return SIMD3(axis(6), axis(10), axis(14))
    }
}
