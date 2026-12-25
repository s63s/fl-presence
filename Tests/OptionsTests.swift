import Foundation
@main enum Tests {
    static func main() throws {
        precondition(displayTitles("26.1.6.5406") == ["FL Studio","FL Studio 26","FL Studio 2026"])
        precondition(resolvedTitle("FL Studio 2026",displayTitles("27.2")) == "FL Studio 2027")
        precondition(resolvedTitle("FL Studio 26",displayTitles("2028.1")) == "FL Studio 28")
        precondition(resolvedTitle("FL Studio 26",displayTitles(nil)) == "FL Studio")
        precondition(displayTitles("20.9").last == "FL Studio 20")
        precondition(githubURL("https://github.com/example/repo") == githubURL("example/repo"))
        precondition(githubURL("https://bad.example/x/y").isEmpty)
        var o = Options()
        let linked = o.activity(0,tempo:0,file:"",start:0,link:githubURL("example/repo"))
        precondition((linked["assets"] as? [String:String])?["large_url"] == "https://github.com/example/repo")
        print("Detected titles",titles)
        func payload(_ mode:Int = 1) -> [String:Any] {
            o.activity(mode,tempo:1285,file:"Private song",start:42)
        }
        precondition(payload()["state"] == nil)
        for title in titles {
            o.title = title
            for icon in icons {
                o.icon = icon
                for i in contexts.indices {
                    o.labels[i] = "My label \(i)"
                    let a = payload(i)
                    precondition(a["name"] as? String == title)
                    precondition(a["details"] as? String == o.labels[i])
                    precondition((a["assets"] as? [String:String])?["large_image"] == (icon == "stock" ? stockURL : icon))
                }
            }
        }
        o.bpm = true
        precondition(payload()["state"] as? String == "128.5 BPM")
        o.project = true
        precondition(payload()["state"] as? String == "Private song · 128.5 BPM")
        o.alias = "Demo"
        precondition(payload()["state"] as? String == "Demo · 128.5 BPM")
        precondition(payload(8)["state"] == nil)
        o.timer = false
        o.dynamic = false
        precondition(payload()["timestamps"] == nil && o.label(3) == o.labels[0])
        let decoded = try JSONDecoder().decode(Options.self,from:JSONEncoder().encode(o))
        precondition(decoded == o)
        print("\(titles.count * icons.count * contexts.count) title, icon and activity combinations passed. Sharing and persistence passed.")
    }
}
