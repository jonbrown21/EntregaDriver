import SwiftUI
import SystemExtensions
import IOKit

@MainActor final class DriverManager: NSObject, ObservableObject, @preconcurrency OSSystemExtensionRequestDelegate {
    @Published var status = "Ready to activate the Entrega serial driver." { didSet { NSLog("Entrega activation: %@", status) } }
    @Published var busy = false
    @Published var needsApproval = false
    @Published var activated = false
    @Published var adapterPresent = false
    @Published var serialPort: String?
    func scanAdapter() {
        var usb: io_iterator_t = 0
        var present = false
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOUSBHostDevice"), &usb) == KERN_SUCCESS {
            defer { IOObjectRelease(usb) }
            var item = IOIteratorNext(usb)
            while item != 0 {
                let vendor = IORegistryEntryCreateCFProperty(item, "idVendor" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber
                let product = IORegistryEntryCreateCFProperty(item, "idProduct" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber
                if vendor?.intValue == 0x1645 && [0x0083, 0x8083].contains(product?.intValue ?? -1) { present = true }
                IOObjectRelease(item)
                item = IOIteratorNext(usb)
            }
        }
        adapterPresent = present
        var ports: io_iterator_t = 0
        var found: String?
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOSerialBSDClient"), &ports) == KERN_SUCCESS {
            defer { IOObjectRelease(ports) }
            var item = IOIteratorNext(ports)
            while item != 0 {
                let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
                let vendor = IORegistryEntrySearchCFProperty(item, kIOServicePlane, "idVendor" as CFString, kCFAllocatorDefault, options) as? NSNumber
                let product = IORegistryEntrySearchCFProperty(item, kIOServicePlane, "idProduct" as CFString, kCFAllocatorDefault, options) as? NSNumber
                if vendor?.intValue == 0x1645 && product?.intValue == 0x0083 {
                    found = IORegistryEntryCreateCFProperty(item, "IOCalloutDevice" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String
                }
                IOObjectRelease(item)
                item = IOIteratorNext(ports)
            }
        }
        serialPort = found
    }
    private var statusRequest: OSSystemExtensionRequest?
    private let driverID = "org.quicktakelab.entrega.serial"
    func checkStatus() {
        scanAdapter()
        guard statusRequest == nil else { return }
        let request = OSSystemExtensionRequest.propertiesRequest(forExtensionWithIdentifier:driverID, queue:.main)
        statusRequest = request
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
    }
    func request(_ request: OSSystemExtensionRequest, foundProperties properties: [OSSystemExtensionProperties]) {
        statusRequest = nil
        activated = properties.contains { $0.isEnabled }
        needsApproval = properties.contains { $0.isAwaitingUserApproval }
        if activated {
            status = "macOS has enabled Entrega Serial."
        } else if needsApproval {
            status = "Finish approval in System Settings, then click Check Status."
        } else {
            status = "The driver is not enabled yet."
        }
    }
    func activate() {
        guard !busy else { return }
        busy = true; needsApproval = false; status = "Preparing your serial connection…"
        let request = OSSystemExtensionRequest.activationRequest(forExtensionWithIdentifier:driverID,queue:.main)
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
    }
    func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {
        busy = false; needsApproval = true
        status = "Allow the driver in System Settings using the steps below."
    }
    func request(_ request: OSSystemExtensionRequest, actionForReplacingExtension existing: OSSystemExtensionProperties, withExtension replacement: OSSystemExtensionProperties) -> OSSystemExtensionRequest.ReplacementAction { .replace }
    func request(_ request: OSSystemExtensionRequest, didFinishWithResult result: OSSystemExtensionRequest.Result) {
        if request === statusRequest { statusRequest = nil; return }
        busy = false; needsApproval = false; activated = result == .completed
        status = result == .completed ? "Driver activated. Connect your Entrega adapter." : "Restart your Mac to finish activating the driver."
    }
    func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
        if request === statusRequest {
            statusRequest = nil
            status = "Couldn’t check driver status: \(error.localizedDescription)"
            return
        }
        busy = false
        let e = error as NSError
        status = "Activation failed: \(e.localizedDescription) (\(e.domain) \(e.code))"
    }
}
struct ApprovalGuide: View {
    @ObservedObject var driver: DriverManager
    @State private var step = 0
    init(driver: DriverManager, initialStep: Int = 0) {
        self.driver = driver
        _step = State(initialValue: initialStep)
    }
    private let titles = ["Open System Settings", "Scroll down to Extensions", "Choose By Category", "Open Driver Extensions", "Turn on Entrega Driver Manager"]
    private let captions = ["We’ll open Login Items & Extensions. Keep this guide beside it.", "Scroll past the background apps to the Extensions section at the bottom.", "Click By Category beside By App to group the extensions by type.", "Find Driver Extensions and click the ⓘ button on its right.", "Find Entrega Driver Manager (Entrega Serial underneath). Turn it on, authenticate if asked, then click Done."]
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:12) {
                if let url = Bundle.main.url(forResource:"Entrega",withExtension:"png"), let image = NSImage(contentsOf:url) {
                    Image(nsImage:image).resizable().scaledToFit().frame(width:65,height:60)
                }
                VStack(alignment:.leading,spacing:4) {
                    Text("Set up Entrega").font(.title2.weight(.semibold))
                    Text(driver.activated ? "Permission granted" : "Allow your Mac to use the serial driver").foregroundStyle(.secondary)
                }
                Spacer()
                Label(driver.activated ? "Allowed" : "Permission needed",systemImage:driver.activated ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.caption).foregroundStyle(driver.activated ? .green : .secondary)
            }.padding(24)
            Divider()
            if driver.activated {
                VStack(spacing:18) {
                    Text("STEP 6 OF 6").font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor)
                    if let url = Bundle.main.url(forResource:"Entrega",withExtension:"png"), let image = NSImage(contentsOf:url) {
                        Image(nsImage:image).resizable().scaledToFit().frame(width:220,height:180)
                    }
                    Text(driver.serialPort != nil ? "Serial port found" : driver.adapterPresent ? "Adapter connected" : "Connect your Entrega adapter")
                        .font(.system(size:27,weight:.semibold,design:.rounded))
                    if let port = driver.serialPort {
                        Label("Your adapter is ready for a serial device.",systemImage:"checkmark.circle.fill").foregroundStyle(.green)
                        Text(port).font(.callout.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                    } else {
                        Text(driver.adapterPresent ? "Your Mac sees the adapter, but its serial port hasn’t appeared yet." : "Plug the adapter into a USB port on your Mac. We’ll detect it automatically.")
                            .multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true).frame(maxWidth:480)
                        Text("Driver permission granted").font(.caption).foregroundStyle(.secondary)
                    }
                }.frame(height:500)
            } else {
                VStack(spacing:12) {
                    Text("STEP \(step + 1) OF 6").font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor)
                    Text(titles[step]).font(.system(size:27,weight:.semibold,design:.rounded))
                    Text(captions[step]).foregroundStyle(.secondary).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true).frame(maxWidth:530,minHeight:40)
                    if driver.status.hasPrefix("Activation failed") { Text(driver.status).font(.caption).foregroundStyle(.red).textSelection(.enabled) }
                    SettingsIllustration(step:step).frame(height:320).padding(.horizontal,22)
                    Text(step == 4 ? driver.status : " ").font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true).frame(maxWidth:530,minHeight:24)
                    HStack(spacing:8) {
                        ForEach(0..<5) { index in
                            Button { withAnimation(.easeInOut(duration:0.2)) { step = index } } label: {
                                Capsule().fill(index == step ? Color.accentColor : Color.secondary.opacity(0.22)).frame(width:index == step ? 24 : 8,height:8)
                            }.buttonStyle(.plain).accessibilityLabel("Step \(index+1): \(titles[index])")
                        }
                    }
                }.padding(.vertical,24).fixedSize(horizontal:false,vertical:true)
            }
            Divider()
            HStack {
                Button("Back") { withAnimation { step -= 1 } }.disabled(step == 0 || driver.activated)
                Spacer()
                if !driver.activated {
                    Button(step == 0 && !driver.needsApproval ? "Begin Setup" : "Open System Settings") {
                        if step == 0 && !CommandLine.arguments.contains("--approval-preview") && !driver.needsApproval { driver.activate() }
                        NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.LoginItems-Settings.extension")!)
                    }
                    if step < 4 {
                        Button("Next") { withAnimation { step += 1 } }.buttonStyle(.borderedProminent)
                    } else {
                        Button("Check Status") { driver.checkStatus() }.buttonStyle(.borderedProminent)
                    }
                } else {
                    Button("Check Again") { driver.checkStatus() }
                    Button(driver.serialPort == nil ? "Close" : "Done") { NSApplication.shared.terminate(nil) }.buttonStyle(.borderedProminent)
                }
            }.padding(20)
        }.frame(width:650).fixedSize(horizontal:false,vertical:true).background(Color(nsColor:.windowBackgroundColor))
            .task {
                while !Task.isCancelled {
                    driver.checkStatus()
                    try? await Task.sleep(nanoseconds:2_000_000_000)
                }
            }
    }
}

// Simplified, scalable illustrations of the actual settings controls. These are
// instructional pictures, not controls that change macOS settings.
struct SettingsIllustration: View {
    let step:Int
    private func row(_ title:String, subtitle:String = "", highlighted:Bool = false) -> some View {
        HStack {
            Image(systemName:title == "Driver Extensions" ? "puzzlepiece.extension.fill" : "square.grid.2x2").foregroundStyle(.secondary)
            VStack(alignment:.leading,spacing:2) { Text(title).font(.system(size:13,weight:highlighted ? .semibold : .regular)); if !subtitle.isEmpty { Text(subtitle).font(.caption2).foregroundStyle(.secondary) } }
            Spacer()
            Image(systemName:"info.circle").foregroundStyle(highlighted ? Color.accentColor : .secondary)
                .padding(5).overlay(Circle().stroke(highlighted ? Color.accentColor : .clear,lineWidth:3))
        }.padding(10).background(highlighted ? Color.accentColor.opacity(0.1) : Color.primary.opacity(0.025),in:RoundedRectangle(cornerRadius:8))
    }
    private func sidebarItem(_ title:String, symbol:String, color:Color, selected:Bool = false) -> some View {
        HStack(spacing:7) {
            Image(systemName:symbol).font(.system(size:12,weight:.medium)).foregroundStyle(.white)
                .frame(width:21,height:21).background(color,in:RoundedRectangle(cornerRadius:5))
            Text(title).font(.system(size:11,weight:selected ? .semibold : .regular))
            Spacer(minLength:0)
        }.foregroundStyle(selected ? Color.white : Color.primary)
            .padding(.horizontal,7).padding(.vertical,4)
            .background(selected ? Color.accentColor : .clear,in:RoundedRectangle(cornerRadius:6))
    }
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:6) {
                Circle().fill(Color(red:1,green:0.36,blue:0.34)).frame(width:9,height:9)
                Circle().fill(Color(red:1,green:0.74,blue:0.23)).frame(width:9,height:9)
                Circle().fill(Color(red:0.17,green:0.79,blue:0.26)).frame(width:9,height:9)
                Spacer()
                Image(systemName:"gearshape").foregroundStyle(.secondary)
                Text("System Settings").font(.system(size:12,weight:.semibold))
                Spacer()
                Color.clear.frame(width:39,height:1)
            }.padding(.horizontal,14).frame(height:34).background(Color(nsColor:.windowBackgroundColor))
            Divider()
            HStack(spacing:0) {
            VStack(alignment:.leading,spacing:4) {
                HStack(spacing:5) { Image(systemName:"magnifyingglass"); Text("Search"); Spacer() }
                    .font(.system(size:11)).foregroundStyle(.secondary).padding(7)
                    .background(Color.primary.opacity(0.05),in:RoundedRectangle(cornerRadius:7)).padding(.bottom,10)
                sidebarItem("General",symbol:"gearshape",color:.gray,selected:true)
                sidebarItem("Appearance",symbol:"circle.lefthalf.filled",color:.blue)
                sidebarItem("Accessibility",symbol:"accessibility",color:.blue)
                sidebarItem("Menu Bar",symbol:"menubar.rectangle",color:.gray)
                sidebarItem("Spotlight",symbol:"magnifyingglass",color:.gray)
                sidebarItem("Privacy & Security",symbol:"hand.raised.fill",color:.blue)
                Spacer(minLength:0)
            }.padding(10).frame(width:160).background(Color(nsColor:.windowBackgroundColor))
            Divider()
            VStack(alignment:.leading,spacing:8) {
                Text("Login Items").font(.headline).padding(.bottom,6)
                if step == 0 {
                    row("Open at Login")
                    row("Allow in the Background")
                    Spacer()
                    Label("This is the page the button opens",systemImage:"arrow.up.left").font(.caption).foregroundStyle(Color.accentColor)
                } else if step == 1 {
                    row("Background apps")
                    HStack { Spacer(); Image(systemName:"arrow.down").font(.system(size:30,weight:.semibold)).foregroundStyle(Color.accentColor); Spacer() }
                    Text("Extensions").font(.headline).padding(10).frame(maxWidth:.infinity,alignment:.leading).background(Color.accentColor.opacity(0.13),in:RoundedRectangle(cornerRadius:8))
                    Text("At the bottom of the page").font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Extensions").font(.caption.weight(.semibold))
                    HStack(spacing:0) {
                        Text("By App").frame(maxWidth:.infinity)
                        Text("By Category").frame(maxWidth:.infinity).padding(.vertical,6).background(Color.accentColor,in:RoundedRectangle(cornerRadius:5)).foregroundStyle(.white)
                    }.font(.caption).background(Color.primary.opacity(0.05),in:RoundedRectangle(cornerRadius:5))
                        .padding(3).overlay(RoundedRectangle(cornerRadius:8).stroke(step == 2 ? Color.accentColor : .clear,lineWidth:3))
                    row("Dock Tiles")
                    row("Driver Extensions",subtitle:"Entrega Serial",highlighted:step == 3)
                    row("File System Extensions")
                }
            }.padding(18).frame(maxWidth:.infinity)
            }
        }.background(Color(nsColor:.controlBackgroundColor),in:RoundedRectangle(cornerRadius:14))
            .clipShape(RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(Color.primary.opacity(0.18)))
            .overlay {
                if step == 4 {
                    RoundedRectangle(cornerRadius:14).fill(.black.opacity(0.18))
                    VStack(spacing:12) {
                        HStack(alignment:.top,spacing:10) {
                            Image(systemName:"puzzlepiece.extension.fill").foregroundStyle(.secondary)
                            VStack(alignment:.leading,spacing:4) {
                                Text("Driver Extensions").font(.system(size:12,weight:.semibold))
                                Text("Connect and control hardware accessories.").font(.system(size:10)).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }.padding(12).background(Color.primary.opacity(0.035),in:RoundedRectangle(cornerRadius:10))
                        HStack(spacing:9) {
                            Image(systemName:"puzzlepiece.extension.fill").foregroundStyle(.secondary)
                            VStack(alignment:.leading,spacing:3) {
                                Text("Entrega Driver Manager").font(.system(size:12,weight:.semibold))
                                Text("Entrega Serial").font(.system(size:10)).foregroundStyle(.secondary)
                            }
                            Spacer(minLength:4)
                            ZStack(alignment:.trailing) {
                                Capsule().fill(Color.accentColor).frame(width:34,height:20)
                                Circle().fill(.white).frame(width:16,height:16).padding(2)
                            }
                            Image(systemName:"ellipsis.circle").font(.system(size:12)).foregroundStyle(.secondary)
                        }.padding(12).background(Color.accentColor.opacity(0.08),in:RoundedRectangle(cornerRadius:10))
                            .overlay(RoundedRectangle(cornerRadius:10).stroke(Color.accentColor,lineWidth:2))
                        Spacer(minLength:20)

                    }.padding(16).frame(width:370,height:280)
                        .background(Color(nsColor:.windowBackgroundColor),in:RoundedRectangle(cornerRadius:14))
                        .overlay(RoundedRectangle(cornerRadius:14).stroke(Color.primary.opacity(0.15)))
                        .shadow(color:.black.opacity(0.2),radius:12,y:5)
                }
            }
            .shadow(color:.black.opacity(0.08),radius:8,y:3)
            .allowsHitTesting(false).accessibilityLabel("Illustration for setup step \(step+1)")
    }
}
@main struct EntregaManagerApp: App {
    @StateObject private var driver = DriverManager()
    var body: some Scene {
        WindowGroup("Entrega Driver Manager") {
            ApprovalGuide(driver:driver)
                .onAppear {
                    if let directory = ProcessInfo.processInfo.environment["ENTREGA_RENDER_GUIDES"] {
                        DispatchQueue.main.asyncAfter(deadline:.now()+1) {
                            for index in 0..<5 {
                                let sample = DriverManager()
                                sample.status = "The driver is not enabled yet."
                                let view = NSHostingView(rootView:ApprovalGuide(driver:sample,initialStep:index))
                                view.setFrameSize(view.fittingSize)
                                view.layoutSubtreeIfNeeded()
                                if let bitmap = view.bitmapImageRepForCachingDisplay(in:view.bounds) {
                                    view.cacheDisplay(in:view.bounds,to:bitmap)
                                    if let png = bitmap.representation(using:.png,properties:[:]) {
                                        try? png.write(to:URL(fileURLWithPath:directory).appendingPathComponent("step-\(index+1).png"))
                                    }
                                }
                            }
                            NSApplication.shared.terminate(nil)
                        }
                        return
                    }
                    if CommandLine.arguments.contains("--approval-preview") {
                        driver.needsApproval = true
                        if let path = ProcessInfo.processInfo.environment["ENTREGA_PREVIEW_IMAGE"] {
                            DispatchQueue.main.asyncAfter(deadline:.now()+2) {
                                guard let view = NSApp.windows.first(where:{$0.isVisible})?.contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in:view.bounds) else { return }
                                view.cacheDisplay(in:view.bounds,to:bitmap)
                                if let png = bitmap.representation(using:.png,properties:[:]) { try? png.write(to:URL(fileURLWithPath:path)) }
                            }
                        }
                    } else if CommandLine.arguments.contains("--activate-driver") { driver.activate() }
                }
        }.windowResizability(.contentSize)
    }
}
