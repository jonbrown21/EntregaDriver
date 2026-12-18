import Foundation
import EntregaDriver

do {
    let args = Array(CommandLine.arguments.dropFirst())
    let action = args.first ?? "list"
    guard ["list", "probe", "initialize", "watch"].contains(action) else {
        throw EntregaError("Usage: entrega-driver list | probe | initialize OriginalU1D8.json")
    }
    if action == "watch" {
        guard args.count == 2 else { throw EntregaError("watch requires the installed vendor image") }
        let records = try JSONDecoder().decode([FirmwareRecord].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
        try VendorStartup.validate(records)
        var attempted = Set<String>()
        while true {
            do {
                let devices = try Adapter.discover()
                let pending = devices.filter { !$0.initialized }
                attempted.formIntersection(Set(pending.map(\.id)))
                for adapter in pending where !attempted.contains(adapter.id) {
                    attempted.insert(adapter.id)
                    do {
                        let channel = try LibUSBChannel(adapter: adapter)
                        defer { channel.close() }
                        try VendorStartup.initialize(channel: channel, records: records)
                        fputs("Entrega startup completed\n", stderr)
                    } catch { fputs("Entrega startup failed: \(error.localizedDescription). Reconnect to retry.\n", stderr) }
                }
            } catch { fputs("Discovery: \(error.localizedDescription)\n", stderr) }
            Thread.sleep(forTimeInterval: 2)
        }
    }
    var adapters = try Adapter.discover()
    if action == "initialize" {
        guard args.count == 2, adapters.count == 1 else { throw EntregaError("Supply a vendor JSON image and connect exactly one Entrega") }
        if !adapters[0].initialized {
            let records = try JSONDecoder().decode([FirmwareRecord].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
            let channel = try LibUSBChannel(adapter: adapters[0])
            defer { channel.close() }
            try VendorStartup.initialize(channel: channel, records: records)
            channel.close()
            for _ in 0..<50 {
                Thread.sleep(forTimeInterval: 0.1)
                adapters = try Adapter.discover()
                if adapters.contains(where: \.initialized) { break }
            }
        }
    }
    adapters.forEach { print($0.description) }
    if action != "list" {
        guard adapters.count == 1, let adapter = adapters.first, adapter.initialized else { throw EntregaError("Exactly one initialized Entrega is required") }
        let channel = try LibUSBChannel(adapter: adapter); defer { channel.close() }
        let serial = try EntregaSerial(channel: channel)
        print("Driver ready: clock \(serial.clock) Hz; device information \(serial.information)")
    } else if adapters.isEmpty { print("Waiting for an Entrega U1-D8 (1645:8083 or 1645:0083)") }
} catch {
    fputs(error.localizedDescription + "\n", stderr); exit(1)
}
