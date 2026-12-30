import Darwin
import Foundation
import IOKit
import IOKit.serial

/// Metadata for a discovered macOS callout serial port (`/dev/cu.*`).
public struct SerialPortInfo: Identifiable, Equatable, Hashable, Sendable {
    public let path: String
    public let productName: String
    public let vendorID: Int?
    public let productID: Int?
    public var id: String { path }

    public var isLikelyProgrammingCable: Bool {
        // FTDI (0x0403), Silicon Labs CP210x (0x10C4), WCH CH340/CH341 (0x1A86), Prolific (0x067B)
        guard let vendorID else {
            let lower = path.lowercased()
            return lower.contains("usbserial") || lower.contains("ftdi") || lower.contains("wch") || lower.contains("slab")
        }
        return [0x0403, 0x10C4, 0x1A86, 0x067B].contains(vendorID)
    }

    public var chipsetLabel: String {
        switch vendorID {
        case 0x0403: "FTDI"
        case 0x10C4: "Silicon Labs CP210x"
        case 0x1A86: "WCH CH34x"
        case 0x067B: "Prolific PL2303"
        default: productName.isEmpty ? "Serial" : productName
        }
    }

    public var displayTitle: String {
        let short = (path as NSString).lastPathComponent
        return productName.isEmpty ? short : "\(productName) (\(short))"
    }
}

public enum SerialError: Error, LocalizedError, Equatable {
    case alreadyOpen
    case notOpen
    case openFailed(String)
    case configFailed(String)
    case writeFailed(String)
    case readFailed(String)
    case unsupportedBaud(Int)

    public var errorDescription: String? {
        switch self {
        case let .openFailed(why): "Could not open serial port: \(why)"
        case let .configFailed(why): "Could not configure serial port: \(why)"
        case let .writeFailed(why): "Serial write failed: \(why)"
        case let .readFailed(why): "Serial read failed: \(why)"
        case .alreadyOpen: "Serial port is already open."
        case .notOpen: "Serial port is not open."
        case let .unsupportedBaud(b): "Unsupported baud rate: \(b)."
        }
    }
}

/// Raw 8N1 serial connection for binary radio cloning protocols (no line framing,
/// exclusive `flock` + `TIOCEXCL`, selectable baud rate, bounded reads).
public actor RawSerialPort {
    public nonisolated let path: String
    public private(set) var baudRate: Int
    private var fd: Int32 = -1

    public init(path: String, baudRate: Int = 9600) {
        self.path = path
        self.baudRate = baudRate
    }

    public func open() throws {
        guard fd < 0 else { throw SerialError.alreadyOpen }
        let descriptor = Darwin.open(path, O_RDWR | O_NOCTTY | O_NONBLOCK)
        guard descriptor >= 0 else {
            throw SerialError.openFailed("\(path): \(String(cString: strerror(errno)))")
        }
        do {
            guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
                throw SerialError.openFailed("\(path) is in use by another program")
            }
            guard ioctl(descriptor, TIOCEXCL) == 0 else {
                throw SerialError.openFailed("\(path) could not be locked exclusively")
            }
            fd = descriptor
            try configure(baudRate: baudRate)
        } catch {
            Darwin.close(descriptor)
            fd = -1
            throw error
        }
    }

    public func configure(baudRate: Int) throws {
        guard fd >= 0 else { throw SerialError.notOpen }
        let speed = try Self.termiosSpeed(baudRate)
        var settings = termios()
        guard tcgetattr(fd, &settings) == 0 else {
            throw SerialError.configFailed(String(cString: strerror(errno)))
        }
        cfmakeraw(&settings)
        settings.c_cflag |= tcflag_t(CS8 | CREAD | CLOCAL)
        settings.c_cflag &= ~tcflag_t(PARENB | CSTOPB | CRTSCTS)
        settings.c_iflag &= ~tcflag_t(IXON | IXOFF | IXANY)
        cfsetispeed(&settings, speed)
        cfsetospeed(&settings, speed)
        guard tcsetattr(fd, TCSANOW, &settings) == 0 else {
            throw SerialError.configFailed(String(cString: strerror(errno)))
        }
        tcflush(fd, TCIOFLUSH)
        self.baudRate = baudRate
    }

    public func flush() {
        if fd >= 0 { tcflush(fd, TCIOFLUSH) }
    }

    public func write(_ data: Data) throws {
        guard fd >= 0 else { throw SerialError.notOpen }
        let bytes = Array(data)
        var offset = 0
        while offset < bytes.count {
            let written = bytes[offset...].withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
            if written > 0 {
                offset += written
            } else if written < 0 && (errno == EAGAIN || errno == EINTR) {
                var p = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                guard poll(&p, 1, 1000) > 0 else {
                    throw SerialError.writeFailed("port did not become writable")
                }
            } else {
                throw SerialError.writeFailed(String(cString: strerror(errno)))
            }
        }
        tcdrain(fd)
    }

    /// Reads available bytes until `timeoutMS` elapses or `maxBytes` are received.
    public func read(maxBytes: Int = 512, timeoutMS: Int32 = 400) throws -> Data {
        guard fd >= 0 else { throw SerialError.notOpen }
        var collected = Data()
        let deadline = Date().addingTimeInterval(Double(timeoutMS) / 1000.0)
        var buffer = [UInt8](repeating: 0, count: min(maxBytes, 4096))

        while collected.count < maxBytes {
            let remainingMS = Int32(max(0, deadline.timeIntervalSinceNow * 1000.0))
            if remainingMS <= 0 && !collected.isEmpty { break }
            var p = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
            let ready = poll(&p, 1, max(10, remainingMS))
            if ready == 0 {
                break
            } else if ready < 0 {
                if errno == EINTR { continue }
                throw SerialError.readFailed(String(cString: strerror(errno)))
            }
            let toRead = min(buffer.count, maxBytes - collected.count)
            let n = buffer.withUnsafeMutableBytes { Darwin.read(fd, $0.baseAddress, toRead) }
            if n > 0 {
                collected.append(contentsOf: buffer[0..<n])
                // Brief settle window after first bytes arrive so short replies stay together.
                if collected.count < maxBytes, deadline.timeIntervalSinceNow > 0.08 {
                    continue
                }
            } else if n < 0 && (errno == EAGAIN || errno == EINTR) {
                continue
            } else {
                break
            }
        }
        return collected
    }

    public func close() {
        if fd >= 0 {
            Darwin.close(fd)
            fd = -1
        }
    }

    deinit {
        if fd >= 0 { Darwin.close(fd) }
    }

    /// Discovers callout serial ports (`/dev/cu.*`) via IOKit, prioritizing USB-serial cables.
    public static func availablePorts() -> [SerialPortInfo] {
        var iterator: io_iterator_t = 0
        guard let matching = IOServiceMatching(kIOSerialBSDServiceValue) else { return [] }
        let dict = matching as NSMutableDictionary
        dict[kIOSerialBSDTypeKey] = kIOSerialBSDAllTypes
        guard IOServiceGetMatchingServices(kIOMainPortDefault, dict, &iterator) == KERN_SUCCESS else {
            return []
        }
        defer { IOObjectRelease(iterator) }

        var ports: [SerialPortInfo] = []
        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }
            guard let path = property(service, key: kIOCalloutDeviceKey) as? String else { continue }
            if path.contains("debug-console") { continue }
            let vid = ancestorIntProperty(service, key: "idVendor")
            let pid = ancestorIntProperty(service, key: "idProduct")
            let product = (ancestorProperty(service, key: "USB Product Name") as? String) ?? ""
            ports.append(SerialPortInfo(path: path, productName: product, vendorID: vid, productID: pid))
        }
        return ports.sorted { a, b in
            if a.isLikelyProgrammingCable != b.isLikelyProgrammingCable {
                return a.isLikelyProgrammingCable
            }
            return a.path < b.path
        }
    }

    private static func termiosSpeed(_ baud: Int) throws -> speed_t {
        switch baud {
        case 9600: speed_t(B9600)
        case 19200: speed_t(B19200)
        case 38400: speed_t(B38400)
        case 57600: speed_t(B57600)
        case 115200: speed_t(B115200)
        default: throw SerialError.unsupportedBaud(baud)
        }
    }

    private static func property(_ entry: io_registry_entry_t, key: String) -> Any? {
        IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    private static func ancestorProperty(_ entry: io_registry_entry_t, key: String) -> Any? {
        IORegistryEntrySearchCFProperty(entry, kIOServicePlane, key as CFString, kCFAllocatorDefault, IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents))
    }

    private static func ancestorIntProperty(_ entry: io_registry_entry_t, key: String) -> Int? {
        (ancestorProperty(entry, key: key) as? NSNumber)?.intValue
    }
}
