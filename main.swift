import AppKit
import Darwin
import CoreMIDI

final class Bridge {
    var client = MIDIClientRef()
    var source = MIDIEndpointRef()
    var destination = MIDIEndpointRef()
    let lock = NSLock()
    var sample = (0,0,0.0)
    func start() {
        let name = "FL Presence" as CFString
        guard MIDIClientCreateWithBlock(name,&client,nil) == noErr else { return }
        let result = MIDIDestinationCreateWithBlock(client,name,&destination) { [weak self] packets,_ in
            guard let self else { return }
            guard packets.pointee.numPackets > 0 else { return }
            let packet = packets.pointee.packet
            if packet.length == 3 {
                self.accept(packet.data.0, Int(packet.data.1) + 128 * Int(packet.data.2))
            }
        }
        guard result == noErr else { return }
        MIDIObjectSetIntegerProperty(destination,kMIDIPropertyUniqueID,0x464C5002)
        if MIDISourceCreate(client,name,&source) == noErr {
            MIDIObjectSetIntegerProperty(source,kMIDIPropertyUniqueID,0x464C5001)
        }
    }
    func accept(_ status:UInt8,_ tempo:Int) {
        guard (224...231).contains(status) else { return }
        lock.lock()
        sample = (Int(status)-224,(100...5220).contains(tempo) ? tempo : 0,ProcessInfo.processInfo.systemUptime)
        lock.unlock()
    }
    func value(_ idle:Double,_ options:Options) -> (Int,Int) {
        lock.lock()
        let (mode,tempo,stamp) = sample
        lock.unlock()
        let age = ProcessInfo.processInfo.systemUptime-stamp
        let valid = stamp > 0 && age < (mode == 7 ? 600 : 16)
        let current = valid ? mode : 0
        if options.dynamic && options.idle && idle >= Double(options.minutes)*60 && current < 5 { return (8,0) }
        return (current, valid ? tempo : 0)
    }
}
let bridge = Bridge()


let args = CommandLine.arguments
let fm = FileManager.default
let root = URL(fileURLWithPath: args[0]).deletingLastPathComponent()
let config = root.appendingPathComponent("id")
func id() -> String? {
    guard let s = try? String(contentsOf: config, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
          (17...20).contains(s.count), UInt64(s) != nil else { return nil }
    return s
}
signal(SIGPIPE, SIG_IGN)
func sendFrame(_ fd:Int32, _ op:UInt32, _ data:Data) -> Bool {
    var frame = [op.littleEndian,UInt32(data.count).littleEndian].withUnsafeBytes { Data($0) }
    frame.append(data)
    return frame.withUnsafeBytes { p in
        var i = 0
        while i < p.count {
            let n = write(fd,p.baseAddress! + i,p.count-i)
            if n <= 0 { return false }
            i += n
        }
        return true
    }
}
func receive(_ fd:Int32, _ count:Int) -> Data? {
    var data = Data(count:count)
    let ok = data.withUnsafeMutableBytes { p -> Bool in
        var i = 0
        while i < count {
            let n = read(fd,p.baseAddress! + i,count-i)
            if n <= 0 { return false }
            i += n
        }
        return true
    }
    return ok ? data : nil
}
// Read only the FL Studio main window, and only after explicit opt-in.
func projectName() -> String {
    guard AXIsProcessTrusted(), let pid = instances().first?.processIdentifier else { return "" }
    let ax = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(ax,0.3)
    var window:CFTypeRef?
    guard AXUIElementCopyAttributeValue(ax,kAXMainWindowAttribute as CFString,&window) == .success,
          let window, CFGetTypeID(window) == AXUIElementGetTypeID() else { return "" }
    var result:CFTypeRef?
    guard AXUIElementCopyAttributeValue(window as! AXUIElement,kAXTitleAttribute as CFString,&result) == .success,
          let title = result as? String, let end = title.range(of:".flp",options:[.backwards,.caseInsensitive]) else { return "" }
    return String(title[..<end.lowerBound]).replacingOccurrences(of:"\\",with:"/").components(separatedBy:"/").last ?? ""
}
func session(_ path:String,_ client:String,_ start:Int) -> Bool {
    var address = sockaddr_un()
    address.sun_family = sa_family_t(AF_UNIX)
    let size = socklen_t(MemoryLayout.size(ofValue:address))
    address.sun_len = UInt8(size)
    guard path.utf8.count < MemoryLayout.size(ofValue:address.sun_path) else { return false }
    withUnsafeMutableBytes(of:&address.sun_path) { $0.copyBytes(from:path.utf8) }
    let fd = socket(AF_UNIX,SOCK_STREAM,0)
    guard fd >= 0 else { return false }
    defer { close(fd) }
    guard withUnsafePointer(to:&address, { p in p.withMemoryRebound(to:sockaddr.self,capacity:1) { connect(fd,$0,size) } }) == 0 else { return false }
    func post(_ op:UInt32,_ body:[String:Any]) -> Bool {
        guard let data = try? JSONSerialization.data(withJSONObject:body) else { return false }
        return sendFrame(fd,op,data)
    }
    guard post(0,["v":1,"client_id":client]) else { return false }
    var ready = false
    var active = false
    var previous = Data()
    var next = 0.0

    while true {
        let now = ProcessInfo.processInfo.systemUptime
        if active && now >= next {
            let options = Options.load()
            let idle = [CGEventType.mouseMoved,.keyDown,.leftMouseDown,.scrollWheel,.leftMouseDragged].map {
                CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:$0)
            }.min() ?? 0
            let (mode,tempo) = bridge.value(idle,options)
            let file = options.project && options.alias.isEmpty && mode != 8 ? projectName() : ""
            let activity = options.activity(mode,tempo:tempo,file:file,start:start)
            if let value = try? JSONSerialization.data(withJSONObject:activity,options:.sortedKeys), value != previous {
                guard post(1,["cmd":"SET_ACTIVITY","args":["pid":getpid(),"activity":activity],"nonce":UUID().uuidString]) else { break }
                previous = value
                next = now + 4
            }
        }
        var check = pollfd(fd:fd,events:Int16(POLLIN),revents:0)
        let n = poll(&check,1,active ? 1500 : 10000)
        if n == 0 && active { continue }
        guard n > 0, let h = receive(fd,8) else { break }
        let words = h.withUnsafeBytes { p in (p.loadUnaligned(as:UInt32.self),p.loadUnaligned(fromByteOffset:4,as:UInt32.self)) }
        guard words.1 <= 1048576, let body = receive(fd,Int(words.1)) else { break }
        if words.0 == 3 { if !sendFrame(fd,4,body) { break }; continue }
        if words.0 == 4 { continue }
        guard words.0 == 1, let obj = try? JSONSerialization.jsonObject(with:body) as? [String:Any] else { break }
        if obj["evt"] as? String == "ERROR" { return false }
        if obj["evt"] as? String == "READY" {
            active = true

        }
        if obj["cmd"] as? String == "SET_ACTIVITY" {
            ready = true
            if args[1] == "rpc" {
                let response = obj["data"] as? [String:Any] ?? [:]
                let summary = response.filter { ["name","assets","details","timestamps"].contains($0.key) }
                let status = "PID \(getpid()) at \(Date()) \(summary)"
                try? status.write(to:root.appendingPathComponent("last-ack"),atomically:true,encoding:.utf8)
            }
        }
    }
    return ready
}
if args.count == 3 && args[1] == "test" {
    exit(session(args[2],"123456789012345678",42) ? 0 : 1)
}
// launchd watches the startup directory. Never read the logs.
guard args.count == 2, args[1] == "rpc" else { exit(0) }
let ws = NSWorkspace.shared
func instances() -> [NSRunningApplication] {
    NSRunningApplication.runningApplications(withBundleIdentifier:"com.image-line.flstudio").filter { !$0.isTerminated }
}
// A log can be created before Launch Services registers the app.
let deadline = Date().addingTimeInterval(5)
while instances().isEmpty && Date() < deadline {
    RunLoop.main.run(until:Date().addingTimeInterval(0.2))
}
let apps = instances()
guard !apps.isEmpty else { exit(0) }
let start = Int((apps.compactMap { $0.launchDate }.min() ?? Date()).timeIntervalSince1970)
var monitors = [pid_t:DispatchSourceProcess]()
func monitorInstances() {
    let current = instances()
    if current.isEmpty { exit(0) }
    for app in current where monitors[app.processIdentifier] == nil {
        let pid = app.processIdentifier
        let monitor = DispatchSource.makeProcessSource(identifier:pid,eventMask:.exit,queue:.main)
        monitors[pid] = monitor
        monitor.setEventHandler {
            monitors.removeValue(forKey:pid)?.cancel()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.3) { monitorInstances() }
        }
        monitor.resume()
        if app.isTerminated {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.3) { monitorInstances() }
        }
    }
}
monitorInstances()
bridge.start()
DispatchQueue.global(qos:.utility).async {
    var delay:UInt32 = 1
    while true {
        if let client = id() {
            for i in 0..<10 {
                let path = fm.temporaryDirectory.appendingPathComponent("discord-ipc-\(i)").path
                if fm.fileExists(atPath:path), session(path,client,start) { delay = 1; break }
            }
        }
        sleep(delay)
        delay = min(30,delay*2)
    }
}
RunLoop.main.run()
