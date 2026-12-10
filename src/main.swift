import AppKit
import CoreMotion
import Network

final class Lab: NSObject, NSApplicationDelegate, CMHeadphoneMotionManagerDelegate {
    let motion = CMHeadphoneMotionManager()
    var server: NWListener?
    var samples: [[String: Any]] = []
    var seq = 0
    var errorText = ""
    var status = "Waiting for headphone motion"
    var lastArrival = 0.0
    let page = Bundle.main.url(forResource: "index", withExtension: "html").flatMap { try? Data(contentsOf: $0) } ?? Data("Missing index.html".utf8)
    func applicationDidFinishLaunching(_ notification: Notification) {
        motion.delegate = self
        motion.startConnectionStatusUpdates()
        startMotion()
        do {
            let p = NWParameters.tcp
            p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: 8765)
            let l = try NWListener(using: p)
            server = l
            l.newConnectionHandler = { [weak self] c in
                c.start(queue: .main)
                c.receive(minimumIncompleteLength: 1, maximumLength: 16384) { data, _, _, _ in
                    guard let self = self, let data = data, let req = String(data: data, encoding: .utf8) else { c.cancel(); return }
                    self.respond(c, req)
                }
            }
            l.stateUpdateHandler = { s in NSLog("Motion Lab HTTP: %@", String(describing: s)) }
            l.start(queue: .main)
        } catch { NSLog("HTTP failure: %@", String(describing: error)) }
    }
    func startMotion() {
        guard !motion.isDeviceMotionActive else { return }
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
            guard let self = self else { return }
            if let error = error { self.errorText = error.localizedDescription }
            guard let m = sample else { return }
            self.errorText = ""; self.status = "Receiving"; self.lastArrival = ProcessInfo.processInfo.systemUptime
            self.seq += 1
            let q = m.attitude.quaternion, r = m.rotationRate, a = m.userAcceleration, g = m.gravity
            self.samples.append(["seq": self.seq, "t": m.timestamp, "q": [q.x,q.y,q.z,q.w], "angles": [m.attitude.yaw,m.attitude.pitch,m.attitude.roll], "gyro": [r.x,r.y,r.z], "acc": [a.x,a.y,a.z], "gravity": [g.x,g.y,g.z]])
            if self.samples.count > 500 { self.samples.removeFirst(self.samples.count - 500) }
        }
    }
    func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) { status = "Headphones connected"; startMotion() }
    func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) { status = "Headphones disconnected"; motion.stopDeviceMotionUpdates() }
    func respond(_ c: NWConnection, _ req: String) {
        let path = req.split(separator: " ").dropFirst().first.map(String.init) ?? "/"
        var body = page, type = "text/html; charset=utf-8", code = "200 OK"
        if path.hasPrefix("/data") {
            let after = Int(path.components(separatedBy: "after=").last ?? "") ?? 0
            let age = lastArrival == 0 ? -1 : ProcessInfo.processInfo.systemUptime - lastArrival
            let result: [String: Any] = ["available":motion.isDeviceMotionAvailable, "active":motion.isDeviceMotionActive, "auth":CMHeadphoneMotionManager.authorizationStatus().rawValue, "age":age, "status":status, "error":errorText, "samples": samples.filter { ($0["seq"] as? Int ?? 0) > after }, "seq":seq]
            body = (try? JSONSerialization.data(withJSONObject: result)) ?? Data("{}".utf8)
            type = "application/json"
        } else if path == "/restart" && req.hasPrefix("POST ") && req.lowercased().contains("origin: http://127.0.0.1:8765") {
            motion.stopDeviceMotionUpdates(); errorText = ""; startMotion()
            body = Data("OK".utf8); type = "text/plain"
        } else if path != "/" { body = Data(); code = "404 Not Found" }
        var packet = Data("HTTP/1.1 \(code)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n".utf8)
        packet.append(body)
        c.send(content: packet, completion: .contentProcessed { _ in c.cancel() })
    }
}
let app = NSApplication.shared
let delegate = Lab()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
