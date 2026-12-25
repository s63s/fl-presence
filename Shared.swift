import AppKit

let support = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/FLPresence")
let preferences = support.appendingPathComponent("settings.json")
let flID = "com.image-line.flstudio"
// Optional release default. A local repository.txt takes precedence.
let releaseRepository = "s63s/fl-presence"
func githubURL(_ input:String) -> String {
    let value = input.trimmingCharacters(in:.whitespacesAndNewlines)
    let slug = value.hasPrefix("https://github.com/") ? String(value.dropFirst(19)) : value
    guard slug.range(of:"^[a-zA-Z0-9-]+/[a-zA-Z0-9_][a-zA-Z0-9_.-]*$",options:.regularExpression) != nil else { return "" }
    return "https://github.com/" + slug
}
let repositoryURL = githubURL((try? String(contentsOf:support.appendingPathComponent("repository.txt"),encoding:.utf8)) ?? releaseRepository)

func displayTitles(_ build:String?) -> [String] {
    guard let first = build?.split(separator:".").first, let major = Int(first) else { return ["FL Studio"] }
    // FL Studio 20 and earlier used version numbers rather than marketing years.
    let short = major >= 2000 ? major - 2000 : major
    guard (1...99).contains(short) else { return ["FL Studio"] }
    if short < 24 { return ["FL Studio","FL Studio \(short)"] }
    return ["FL Studio","FL Studio \(short)","FL Studio \(2000+short)"]
}
func detectedTitles() -> [String] {
    let running = NSRunningApplication.runningApplications(withBundleIdentifier:flID)
    let url = (running.first(where: { $0.isActive }) ?? running.first)?.bundleURL
        ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier:flID)
    guard let url, let bundle = Bundle(url:url) else { return displayTitles(nil) }
    let build = bundle.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String
        ?? bundle.object(forInfoDictionaryKey:"CFBundleVersion") as? String
    return displayTitles(build)
}
let titles = detectedTitles()
func style(_ title:String) -> Int {
    if title == "short" { return 1 }
    if title == "year" { return 2 }
    guard title.hasPrefix("FL Studio "),let suffix = title.split(separator:" ").last,Int(suffix) != nil else { return 0 }
    return suffix.count == 4 ? 2 : 1
}
func resolvedTitle(_ stored:String,_ choices:[String]) -> String {
    choices[min(style(stored),choices.count-1)]
}
let contexts = ["Default","Mixer","Channel Rack","Playlist","Piano Roll","Recording","Playback","Export","Away"]
let defaults = ["Working on a track","Mixing a track","Making beats","Arranging a track","Writing melodies","Recording","Listening back","Exporting a track","Taking a break"]
let icons = ["windows","zoom","retro","mac","stock","light","white"]
let stockURL = "https://www.image-line.com/static/assets/fl-studio-app-icon-512.png"

func compact(_ text:String, limit:Int = 120) -> String {
    var result = ""
    for c in text.trimmingCharacters(in:.whitespacesAndNewlines) {
        if result.utf8.count + String(c).utf8.count > limit { break }
        result.append(c)
    }
    return result
}
struct Options: Codable, Equatable {
    var title = titles[0], icon = "stock", labels = defaults
    var bpm = false, project = false, timer = true, dynamic = true, idle = true
    var minutes = 5, alias = ""
    static func load() -> Options {
        if let data = try? Data(contentsOf:preferences),
           var o = try? JSONDecoder().decode(Options.self,from:data),
           o.labels.count == defaults.count, icons.contains(o.icon), 
           (1...60).contains(o.minutes) { o.title = resolvedTitle(o.title,titles); return o }
        return Options()
    }
    var image:String {
        if icon == "stock" { return stockURL }
        return icon
    }
    func label(_ index:Int) -> String {
        let i = dynamic ? index : 0
        let value = compact(labels[i])
        return value.utf8.count < 2 ? defaults[i] : value
    }
    func activity(_ mode:Int, tempo:Int, file:String, start:Int, link:String = repositoryURL) -> [String:Any] {
        var assets = ["large_image":image,"large_text":title + " · macOS"]
        if !link.isEmpty { assets["large_url"] = link }
        var a:[String:Any] = ["name":title,"type":0,"details":label(mode),
            "assets":assets]
        var parts = [String]()
        if project && mode != 8 {
            let name = compact(alias.isEmpty ? file : alias,limit:90)
            if !name.isEmpty { parts.append(name) }
        }
        if bpm && tempo > 0 && mode != 8 {
            parts.append((tempo % 10 == 0 ? String(tempo/10) : String(format:"%.1f",Double(tempo)/10))+" BPM")
        }
        let state = parts.joined(separator:" · ")
        if state.utf8.count >= 2 { a["state"] = state }
        if timer { a["timestamps"] = ["start":start] }
        return a
    }
}
