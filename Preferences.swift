import SwiftUI
import AppKit

let artworkFolder = Bundle.main.resourceURL!.appendingPathComponent("Icons")
let names = ["Windows","Zoom","Retro","Mac","Official","Light","White"]
func iconImage(_ key:String) -> NSImage {
    NSImage(contentsOf:artworkFolder.appendingPathComponent(key+".png")) ?? NSImage(named:NSImage.applicationIconName)!
}
final class Delegate:NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication) -> Bool { true }
    func applicationDidFinishLaunching(_ notification:Notification) { NSApp.activate(ignoringOtherApps:true) }
}
@main struct SettingsApp:App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body:some Scene {
        Window("FL Presence",id:"settings") {
            SettingsView().preferredColorScheme(.dark)
        }.windowResizability(.contentSize)
    }
}
struct SettingsView:View {
    @State private var o = Options.load()
    @State private var saved = Options.load()
    @State private var page = 0
    @State private var mode = 4
    @State private var status = ""
    let accent = Color(red:1,green:0.58,blue:0.22)
    var preview:some View {
        HStack(spacing:14) {
            Image(nsImage:iconImage(o.icon)).resizable().scaledToFit().frame(width:78,height:78)
            VStack(alignment:.leading,spacing:4) {
                Text(o.title).font(.headline)
                Text(o.label(mode)).lineLimit(1)
                if let line = o.activity(mode,tempo:1280,file:"Midnight",start:0)["state"] as? String {
                    Text(line).foregroundStyle(.secondary).lineLimit(1)
                }
                if o.timer { Label("24:36 elapsed",systemImage:"clock").font(.caption).monospacedDigit().foregroundStyle(.secondary) }
            }
            Spacer()
            VStack(alignment:.trailing,spacing:8) {
                Text("PREVIEW").font(.caption2.bold()).tracking(1.4).foregroundStyle(.secondary)
                Picker("View",selection:$mode) {
                    ForEach(contexts.indices,id:\.self) { i in Text(contexts[i]).tag(i) }
                }.labelsHidden().frame(width:122)
            }
        }.padding(15).frame(height:120).background(Color.black.opacity(0.27),in:RoundedRectangle(cornerRadius:16))
    }
    var display:some View {
        VStack(alignment:.leading,spacing:15) {
            Text("Display name").font(.headline)
            Picker("Name",selection:$o.title) {
                ForEach(titles,id:\.self) { Text($0).tag($0) }
            }.labelsHidden().pickerStyle(.segmented)
            Divider()
            Text("Discord artwork").font(.headline)
            HStack(spacing:7) {
                ForEach(icons.indices,id:\.self) { i in
                    Button { o.icon = icons[i] } label:{
                        VStack(spacing:6) {
                            Image(nsImage:iconImage(icons[i])).resizable().scaledToFit().frame(width:49,height:49)
                            Text(names[i]).font(.caption)
                        }.frame(width:65,height:85)
                        .background(.white.opacity(o.icon == icons[i] ? 0.10 : 0.035),in:RoundedRectangle(cornerRadius:13))
                        .overlay(RoundedRectangle(cornerRadius:13).stroke(o.icon == icons[i] ? accent : .clear,lineWidth:2))
                    }.buttonStyle(.plain).accessibilityLabel(names[i])
                }
            }
        }
    }
    var sharing:some View {
        VStack(alignment:.leading,spacing:12) {
            Toggle("Show elapsed time",isOn:$o.timer)
            Toggle("Show tempo in BPM",isOn:$o.bpm)
            Toggle("Show project name",isOn:$o.project)
            TextField("Public alias (optional)",text:$o.alias).disabled(!o.project)
            Text("An alias replaces the filename. Without one, the helper looks for an .flp title using macOS Accessibility. If unavailable, the project is hidden.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Divider()
            Toggle("Change activity with FL Studio",isOn:$o.dynamic)
            Toggle("Show away status when idle",isOn:$o.idle).disabled(!o.dynamic)
            Stepper("Away after \(o.minutes) min of Mac inactivity",value:$o.minutes,in:1...60).disabled(!o.dynamic || !o.idle)
        }.toggleStyle(.switch).controlSize(.small)
    }
    var activities:some View {
        VStack(spacing:8) {
            ForEach(contexts.indices,id:\.self) { i in
                HStack {
                    Text(contexts[i]).frame(width:108,alignment:.leading).foregroundStyle(.secondary)
                    TextField(defaults[i],text:$o.labels[i],onEditingChanged:{ editing in if editing { mode = i } })
                }
            }
            HStack { Text("Blank labels use the default text.").font(.caption).foregroundStyle(.secondary); Spacer()
                Button("Reset labels") { o.labels = defaults }
            }
        }
    }
    func save() {
        do {
            try FileManager.default.createDirectory(at:support,withIntermediateDirectories:true)
            for i in defaults.indices {
                o.labels[i] = compact(o.labels[i])
                if o.labels[i].utf8.count < 2 { o.labels[i] = defaults[i] }
            }
            o.alias = compact(o.alias,limit:90)
            try JSONEncoder().encode(o).write(to:preferences,options:.atomic)
            saved = o
            status = "Saved"
        } catch { status = error.localizedDescription }
    }
    var body:some View {
        VStack(spacing:16) {
            preview
            Picker("Settings",selection:$page) {
                Text("Appearance").tag(0)
                Text("Sharing").tag(1)
                Text("Activity labels").tag(2)
                Text("Startup").tag(3)
            }.pickerStyle(.segmented).labelsHidden()
            Group {
                if page == 0 { display } else if page == 1 { sharing } else if page == 2 { activities } else { StartupView() }
            }.frame(maxWidth:.infinity,minHeight:page == 0 ? 210 : 340,alignment:.topLeading)
            if page != 3 {
            Divider()
            HStack {
                Text(status.isEmpty ? (saved == o ? "" : "Unsaved changes") : status).font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Revert") { o = saved }.disabled(o == saved)
                Button("Save changes",action:save).keyboardShortcut("s").buttonStyle(.borderedProminent).disabled(o == saved)
            }
            }
        }.padding(22).frame(width:548).tint(accent).onChange(of:o) { status = "" }
    }
}
