import AppKit
import SwiftUI

enum Service {
    static let label = "local.flpresence.listener"
    static let domain = "gui/\(getuid())"
    static let job = domain + "/" + label
    static let plist = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist")
    static let logs = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Documents/Image-Line/FL Studio/Support/Logs/Startup").path
    static func read() throws -> [String:Any] {
        let data = try Data(contentsOf:plist)
        guard let config = try PropertyListSerialization.propertyList(from:data,format:nil) as? [String:Any],
              config["Label"] as? String == label,
              config["ProgramArguments"] as? [String] == [support.appendingPathComponent("Presence").path,"rpc"]
        else { throw CocoaError(.fileReadCorruptFile) }
        return config
    }
    @discardableResult static func run(_ args:[String]) throws -> String {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath:"/bin/launchctl")
        p.arguments = args
        p.standardOutput = pipe
        p.standardError = pipe
        try p.run()
        let output = String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
        p.waitUntilExit()
        guard p.terminationStatus == 0 else {
            throw NSError(domain:label,code:Int(p.terminationStatus),userInfo:[NSLocalizedDescriptionKey:output])
        }
        return output
    }
    static var open:Bool { !NSRunningApplication.runningApplications(withBundleIdentifier:flID).isEmpty }
    static var running:Bool { (try? run(["print",job]).contains("state = running")) ?? false }
    static func update(automatic:Bool,login:Bool) throws {
        var config = try read()
        let original = try Data(contentsOf:plist)
        let wasRunning = running
        config["WatchPaths"] = automatic ? [logs] : nil
        config["RunAtLoad"] = login ? true : nil
        let data = try PropertyListSerialization.data(fromPropertyList:config,format:.xml,options:0)
        if (try? run(["print",job])) != nil { try run(["bootout",job]) }
        do {
            try data.write(to:plist,options:.atomic)
            try run(["bootstrap",domain,plist.path])
        } catch {
            try? original.write(to:plist,options:.atomic)
            _ = try? run(["bootstrap",domain,plist.path])
            throw error
        }
        if open && (wasRunning || automatic) { try run(["kickstart",job]) }
    }
}

struct StartupView:View {
    @State private var automatic = true
    @State private var login = false
    @State private var installed = false
    @State private var running = false
    @State private var studio = false
    @State private var error = ""
    func refresh() {
        studio = Service.open
        running = Service.running
    }
    func act(_ action:() throws -> Void) {
        error = ""
        do { try action() } catch { self.error = error.localizedDescription }
        refresh()
    }
    func toggle(_ name:String,_ value:Binding<Bool>,_ isWatch:Bool) -> some View {
        Toggle(name,isOn:Binding(get:{value.wrappedValue},set:{ new in
            act {
                try Service.update(automatic:isWatch ? new : automatic,login:isWatch ? login : new)
                value.wrappedValue = new
            }
        })).toggleStyle(.switch).disabled(!installed)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Circle().fill(running ? Color.green : Color.secondary).frame(width:9,height:9)
                Text(running ? "Presence is running" : "Presence is stopped").font(.headline)
                Spacer()
                Text(studio ? "FL Studio open" : "FL Studio closed").foregroundStyle(.secondary)
            }
            Divider()
            toggle("Start when FL Studio opens",$automatic,true)
            Text("macOS watches the startup folder. The helper exits when you quit FL Studio.").foregroundStyle(.secondary).font(.callout).fixedSize(horizontal:false,vertical:true)
            toggle("Check for FL Studio at login",$login,false)
            Text("Run a brief check when you sign in, then exit if FL Studio is closed.").foregroundStyle(.secondary).font(.callout).fixedSize(horizontal:false,vertical:true)
            Divider()
            HStack {
                Button(running ? "Restart helper" : "Start helper") {
                    act { try Service.run(["kickstart","-k",Service.job]) }
                }.disabled(!installed || !studio)
                Button("Stop helper") { act { try Service.run(["kill","SIGTERM",Service.job]) } }.disabled(!installed || !running)
            }
            Text(error.isEmpty ? "Startup changes apply immediately. Stopping ends the current session." : error)
                .foregroundStyle(error.isEmpty ? Color.secondary : Color.orange).font(.caption).fixedSize(horizontal:false,vertical:true)
        }.onAppear {
            act {
                let config = try Service.read()
                automatic = config["WatchPaths"] != nil
                login = config["RunAtLoad"] as? Bool ?? false
                installed = true
            }
        }.onReceive(Timer.publish(every:3,on:.main,in:.common).autoconnect()) { _ in refresh() }
    }
}
