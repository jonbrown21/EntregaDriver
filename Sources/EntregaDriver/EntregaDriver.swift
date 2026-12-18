import Foundation
import CryptoKit
import CEntregaUSB

public struct EntregaError: Error, LocalizedError {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}
public struct Adapter: Identifiable, Hashable, Sendable {
    public let product: UInt16
    public let bus: UInt8
    public let address: UInt8
    public var id: String { "\(bus):\(address):\(product)" }
    public var initialized: Bool { product == 0x0083 }
    public var description: String { "Entrega U1-D8 · USB \(bus):\(address) · " + (initialized ? "Ready" : "Needs driver startup") }
    public static func discover() throws -> [Adapter] {
        var raw = [eg_device](repeating: eg_device(), count: 32)
        let n = eg_devices(&raw, Int32(raw.count))
        guard n >= 0 else { throw EntregaError(String(cString: eg_error(n))) }
        return raw.prefix(min(Int(n), raw.count)).map { Adapter(product: $0.product, bus: $0.bus, address: $0.address) }
    }
}
public protocol USBChannel: AnyObject {
    func control(type: UInt8, request: UInt8, value: UInt16, bytes: [UInt8], readLength: Int) throws -> [UInt8]
    func write(_ bytes: [UInt8]) throws -> Int
    func read(maximum: Int, timeout: UInt32) throws -> [UInt8]
}
public final class LibUSBChannel: USBChannel {
    private var connection: OpaquePointer?
    public init(adapter: Adapter) throws {
        var error: Int32 = 0
        connection = eg_open(adapter.product, adapter.bus, adapter.address, &error)
        guard connection != nil else { throw EntregaError("Open adapter: " + String(cString: eg_error(error))) }
        if adapter.initialized {
            let result = eg_claim(connection)
            if result < 0 { close(); throw EntregaError("Claim serial interface: " + String(cString: eg_error(result))) }
        }
    }
    public func close() { if let connection { eg_close(connection); self.connection = nil } }
    deinit { close() }
    public func control(type: UInt8, request: UInt8, value: UInt16, bytes: [UInt8] = [], readLength: Int = 0) throws -> [UInt8] {
        guard connection != nil else { throw EntregaError("Adapter closed") }
        var data = readLength > 0 ? [UInt8](repeating: 0, count: readLength) : bytes
        let expected = data.count
        let result = eg_control(connection, type, request, value, &data, UInt16(expected), 1000)
        guard result >= 0 else { throw EntregaError("USB request \(String(request, radix: 16)): " + String(cString: eg_error(result))) }
        guard result == expected else { throw EntregaError("Short USB control transfer \(result)/\(expected)") }
        return readLength > 0 ? data : []
    }
    public func write(_ bytes: [UInt8]) throws -> Int {
        guard connection != nil else { throw EntregaError("Adapter closed") }
        var data = Array(bytes.prefix(64)); var actual: Int32 = 0
        let result = eg_bulk(connection, 0x01, &data, Int32(data.count), &actual, 1000)
        guard result == 0 else { throw EntregaError("USB write: " + String(cString: eg_error(result))) }
        return Int(actual)
    }
    public func read(maximum: Int, timeout: UInt32) throws -> [UInt8] {
        guard connection != nil, (1...65536).contains(maximum) else { throw EntregaError("Adapter closed or invalid read size") }
        var data = [UInt8](repeating: 0, count: maximum); var actual: Int32 = 0
        let result = eg_bulk(connection, 0x81, &data, Int32(maximum), &actual, timeout)
        if result == -7 { return Array(data.prefix(Int(actual))) }
        guard result == 0 else { throw EntregaError("USB read: " + String(cString: eg_error(result))) }
        return Array(data.prefix(Int(actual)))
    }
}
public struct FirmwareRecord: Codable, Sendable {
    public let address: UInt16
    public let bytes: [UInt8]
    public init(address: UInt16, bytes: [UInt8]) { self.address = address; self.bytes = bytes }
}
public enum VendorStartup {
    public static func validate(_ records: [FirmwareRecord]) throws {
        guard records.count == 300, records.reduce(0, { $0 + $1.bytes.count }) == 4654,
              records.first?.address == 0, records.first?.bytes == [2, 5, 0xd8] else { throw EntregaError("Wrong or incomplete U1-D8 image") }
        var locations = Set<Int>()
        for record in records {
            guard (1...16).contains(record.bytes.count), Int(record.address) + record.bytes.count <= 0x1b40 else { throw EntregaError("Invalid RAM range") }
            for address in Int(record.address)..<(Int(record.address) + record.bytes.count) {
                guard locations.insert(address).inserted else { throw EntregaError("Overlapping firmware records") }
            }
        }
        let digest = SHA256.hash(data: Data(records.flatMap(\.bytes))).map { String(format: "%02x", $0) }.joined()
        guard digest == "894aebd0189e88e61040c6ac7efd2086866278b7d0c6f9336deda7ef3d0aded2" else { throw EntregaError("Original vendor image checksum mismatch") }
        let addressed = records.flatMap { [UInt8($0.address >> 8), UInt8($0.address & 255), UInt8($0.bytes.count)] + $0.bytes }
        let recordDigest = SHA256.hash(data: Data(addressed)).map { String(format: "%02x", $0) }.joined()
        guard recordDigest == "3075cef7c0df9f6a8bbbb13108d5d4a5546bc7de78dd11034f864e2387de3d70" else { throw EntregaError("Original vendor record addresses differ") }
    }
    public static func initialize(channel: USBChannel, records: [FirmwareRecord]) throws {
        try validate(records)
        func write(_ address: UInt16, _ bytes: [UInt8]) throws {
            _ = try channel.control(type: 0x40, request: 0xa0, value: address, bytes: bytes, readLength: 0)
        }
        try write(0x7f92, [1])
        for record in records { try write(record.address, record.bytes) }
        for record in records {
            let readback = try channel.control(type: 0xc0, request: 0xa0, value: record.address, bytes: [], readLength: record.bytes.count)
            guard readback == record.bytes else { throw EntregaError("RAM verification failed; CPU remains stopped") }
        }
        try write(0x7f92, [0])
    }
}
public protocol SerialTransport: AnyObject {
    func configure(baud: Int, evenParity: Bool) throws
    func prepare() throws
    func wake() throws
    func write(_ bytes: [UInt8]) throws -> Int
    func read(maximum: Int, timeout: UInt32) throws -> [UInt8]
}
public final class EntregaSerial: SerialTransport {
    public let channel: USBChannel
    public let clock: Int
    public let information: [UInt8]
    private var pending: [UInt8] = []
    public init(channel: USBChannel) throws {
        self.channel = channel
        information = try channel.control(type: 0xc0, request: 0x80, value: 0, bytes: [], readLength: 6)
        guard information.count == 6 else { throw EntregaError("Incomplete device information") }
        let maxBaud = ((Int(information[4]) << 8) | Int(information[5])) << 4
        clock = (57600...460800).contains(maxBaud) ? ([0x10: 1843200, 0x18: 1843200, 0x20: 3686400, 0x36: 3686400, 0x73: 7372800][Int(information[3])] ?? 3686400) : 3686400
    }
    private func command(_ request: UInt8, _ value: UInt16) throws {
        _ = try channel.control(type: 0x40, request: request, value: value, bytes: [], readLength: 0)
    }
    public func configure(baud: Int, evenParity: Bool) throws {
        guard [9600, 19200, 38400, 57600].contains(baud) else { throw EntregaError("Unsupported baud rate") }
        try command(0, UInt16((clock / baud) >> 4)); try command(1, 0); try command(2, 3); try command(3, evenParity ? 1 : 0)
    }
    public func prepare() throws { try command(0x0b, 1); try command(0x0a, 1); try command(0x10, 0) }
    public func wake() throws { try command(0x0a, 1); try command(0x0b, 0) }
    public func write(_ bytes: [UInt8]) throws -> Int { try channel.write(bytes) }
    public func read(maximum: Int, timeout: UInt32) throws -> [UInt8] {
        if pending.isEmpty { pending = try channel.read(maximum: 64, timeout: timeout) }
        let result = Array(pending.prefix(maximum)); pending.removeFirst(result.count); return result
    }
}
