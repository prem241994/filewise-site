// Renders index.html to video frames, one PNG per frame, by calling render(t) in WebKit.
// Usage (see README.md):
//   swiftc -O render.swift -o .build/render
//   .build/render <frames-dir> [fps]          every frame, 0 … DURATION
//   .build/render <frames-dir> stills 1 4.5   just these moments (for checking)
import AppKit
import WebKit

@MainActor final class Renderer: NSObject, WKNavigationDelegate {
    let web: WKWebView
    private var loaded: CheckedContinuation<Void, Never>?

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1920, height: 1080), configuration: config)
        super.init()
        web.navigationDelegate = self
    }

    func load(_ file: URL) async {
        await withCheckedContinuation { c in
            loaded = c
            var parts = URLComponents(url: file, resolvingAgainstBaseURL: false)!
            parts.query = "render"
            web.loadFileURL(parts.url!, allowingReadAccessTo: file.deletingLastPathComponent())
        }
        // Wait until every picture is decoded.
        while (try? await web.evaluateJavaScript("window.__ready")) as? Bool != true {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        MainActor.assumeIsolated { loaded?.resume(); loaded = nil }
    }

    func duration() async -> Double { (try? await web.evaluateJavaScript("DURATION")) as? Double ?? 0 }

    /// Draws the moment t and saves it as a 1920×1080 PNG.
    func frame(at t: Double, to url: URL) async {
        _ = try? await web.evaluateJavaScript("render(\(t)); document.body.offsetHeight")
        let config = WKSnapshotConfiguration()
        config.rect = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        config.afterScreenUpdates = true
        guard let image = try? await web.takeSnapshot(configuration: config) else { return }
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1920, pixelsHigh: 1080, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(in: NSRect(x: 0, y: 0, width: 1920, height: 1080))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}

@main @MainActor struct Main {
    static func main() async {
        _ = NSApplication.shared
        let args = CommandLine.arguments
        guard args.count > 1 else { print("usage: render <frames-dir> [fps | stills t…]"); exit(1) }
        let out = URL(fileURLWithPath: args[1])
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        // index.html sits next to this file.
        let page = URL(fileURLWithPath: #filePath).absoluteURL.deletingLastPathComponent().appendingPathComponent("index.html")
        let renderer = Renderer()
        await renderer.load(page)

        // "cues" writes the sound-effect list (CUES in index.html) as JSON, for sfx.swift.
        if args.count > 2, args[2] == "cues" {
            let json = (try? await renderer.web.evaluateJavaScript("JSON.stringify({duration: DURATION, cues: CUES})")) as? String ?? "{}"
            try? json.write(to: out.appendingPathComponent("cues.json"), atomically: true, encoding: .utf8)
            return
        }
        if args.count > 2, args[2] == "stills" {
            for value in args.dropFirst(3) {
                guard let t = Double(value) else { continue }
                await renderer.frame(at: t, to: out.appendingPathComponent("still-\(value).png"))
            }
            return
        }
        let fps = args.count > 2 ? Double(args[2]) ?? 30 : 30
        let count = Int((await renderer.duration() * fps).rounded())
        for i in 0..<count {
            await renderer.frame(at: Double(i) / fps, to: out.appendingPathComponent(String(format: "f%05d.png", i)))
            if i % 60 == 0 { print("frame \(i) of \(count)") }
        }
        print("done: \(count) frames")
    }
}
