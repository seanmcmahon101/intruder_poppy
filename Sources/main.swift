import AppKit
import ServiceManagement

/// Move small images inside one stationary surface. This avoids asking the
/// window server to reposition and rescale a panel on every animation frame.
final class StageWindow: NSPanel {
    let cat = CALayer()
    let mouse = CALayer()
    let bird = CALayer()
    private var area = CGRect.zero
    private var expanded = false
    private let root = CALayer()
    private var cycle = [Int: CGImage]()
    private var cycleID = 0

    init() {
        super.init(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],
                   backing:.buffered,defer:true)
        isOpaque = false
        hasShadow = false
        backgroundColor = .clear
        level = .floating
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        animationBehavior = .none
        root.masksToBounds = true
        contentView?.layer = root
        contentView?.wantsLayer = true
        for layer in [mouse,cat,bird] {
            layer.anchorPoint = pt(0.5,0)
            root.addSublayer(layer)
        }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func place(in area: CGRect, scale: CGFloat) {
        self.area = area
        expanded = false
        setFrame(CGRect(origin:area.origin,size:CGSize(width:area.width,height:ceil(778*scale)+4)),display:false)
        root.frame = contentView!.bounds
        cycle.removeAll()
    }

    private func image(_ size: CGSize, scale: CGFloat, draw: (Canvas) -> Void) -> CGImage {
        let resolution = min(2,backingScaleFactor)
        let w = Int(ceil(size.width*resolution)), h = Int(ceil(size.height*resolution))
        let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,
                            space:CGColorSpace(name:CGColorSpace.sRGB)!,
                            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.translateBy(x:CGFloat(w)/2,y:2*resolution)
        ctx.scaleBy(x:scale*resolution,y:-scale*resolution)
        draw(Canvas(ctx))
        return ctx.makeImage()!
    }

    private func sprite(_ pose: Pose, scale: CGFloat) -> CGImage {
        // Only keep the current repeating stride. Landings, blinks and
        // transitions always get their own freshly drawn frames.
        let id = Int(pose.dir) * (pose.run == 1 ? 2 : 1)
        if cycleID != id { cycleID = id; cycle.removeAll() }
        if !pose.tracking && pose.gait == 1 && pose.expression.open == 1 && pose.tailRoom > 259 {
            let frame = Int((pose.stride/tau*24).rounded()) % 24
            if let cached = cycle[frame] { return cached }
            var step = pose
            step.stride = CGFloat(frame)*tau/24
            step.swing = 0.5*sin(step.stride)
            step.time = step.stride / 3.8
            let result = image(cat.bounds.size,scale:scale) { $0.poppy(step) }
            cycle[frame] = result
            return result
        }
        return image(cat.bounds.size,scale:scale) { $0.poppy(pose) }
    }

    func displayScene(_ scene: Scene, scale: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let tall = scene.pose.cling > 0 || scene.bird != nil || scene.pose.height > 365
        if tall != expanded {
            expanded = tall
            let h = tall ? area.height : ceil(778*scale)+4
            setFrame(CGRect(origin:area.origin,size:CGSize(width:area.width,height:h)),display:false)
            root.frame = contentView!.bounds
        }
        bird.isHidden = scene.bird == nil
        if let flight = scene.bird {
            let size = ceil(156*scale)
            bird.bounds.size = CGSize(width:size,height:size)
            bird.position = pt(flight.point.x*scale,flight.point.y*scale-size/2)
            bird.contents = image(bird.bounds.size,scale:scale) { art in
                art.group(0,-74) { art.robin(flight) }
            }
        }
        mouse.isHidden = scene.mouseX == nil
        if let x = scene.mouseX {
            mouse.bounds.size = CGSize(width:ceil(184*scale),height:ceil(68*scale)+4)
            mouse.zPosition = scene.pose.mouseHeight > 80 ? 1 : 0
            mouse.position = pt(x*scale,scene.pose.mouseHeight*scale)
            mouse.contents = image(mouse.bounds.size,scale:scale) { $0.mouse(scene.pose) }
        }
        cat.bounds.size = CGSize(width:ceil(556*scale),height:ceil(405*scale)+5)
        cat.position = pt(scene.x*scale,scene.pose.height*scale)
        cat.contents = sprite(scene.pose,scale:scale)
        CATransaction.commit()
        if !isVisible { orderFrontRegardless() }
    }

    func hide() {
        orderOut(nil)
        cycle.removeAll()
    }
}

func menuIcon() -> NSImage {
    let icon = NSImage(size:NSSize(width:21,height:19),flipped:true) { _ in
        guard let g = NSGraphicsContext.current?.cgContext else { return false }
        let c = Canvas(g)
        c.fill(Line(2,9).q(1,5,2,1.7).q(3,1,7,4).q(10.5,3,14,4)
               .q(18,1,19,1.7).q(20,5,19,9).c(23,20,-2,20,2,9),outline)
        g.setBlendMode(.clear)
        for x: CGFloat in [6.7,14.3] { c.oval(x,10,1.45,1.85,white) }
        c.stroke(Line(9.7,12.7).l(10.5,13.4).l(11.3,12.7),white,1.2)
        return true
    }
    icon.isTemplate = true
    return icon
}

final class PoppyApp: NSObject, NSApplicationDelegate {
    private let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    private let toggle = NSSwitch()
    private let stage = StageWindow()
    private var cursor = CursorPlay()
    private var play = Playground(width:3000)
    private var area = CGRect.zero
    private var scale: CGFloat = 0.38
    private var timer: Timer?
    private var lastScene: Scene?
    private var sinceDraw: CGFloat = 0
    private var lastTick = 0.0
    private var fps = 0.0
    private var asleep = false
    private let smoke = CommandLine.arguments.contains("--smoke-test")
    private var enabled: Bool { toggle.state == .on }
    private var observed = Set<Act>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let prefs = UserDefaults.standard
        prefs.register(defaults:["PoppyOn":true])
        status.button?.image = menuIcon()
        status.button?.setAccessibilityLabel("Poppy")
        let menu = NSMenu()
        let row = NSMenuItem()
        let container = NSView(frame:NSRect(x:0,y:0,width:166,height:35))
        let label = NSTextField(labelWithString:"Poppy")
        label.font = .menuFont(ofSize:0)
        label.sizeToFit()
        label.setFrameOrigin(pt(14,(35-label.frame.height)/2))
        container.addSubview(label)
        toggle.sizeToFit()
        toggle.setFrameOrigin(pt(152-toggle.frame.width,(35-toggle.frame.height)/2))
        toggle.setAccessibilityLabel("Show Poppy")
        toggle.state = smoke || prefs.bool(forKey:"PoppyOn") ? .on : .off
        toggle.target = self
        toggle.action = #selector(switched)
        container.addSubview(toggle)
        row.view = container
        menu.addItem(row)
        menu.addItem(.separator())
        menu.addItem(withTitle:"Quit Poppy",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        status.menu = menu

        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
            nc.addObserver(self,selector:#selector(suspend),name:name,object:nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
            nc.addObserver(self,selector:#selector(resume),name:name,object:nil)
        }
        if CommandLine.arguments.contains("--login-status") {
            print("Login item: \(loginState), switch: \(enabled ? "On" : "Off")")
            NSApp.terminate(nil)
            return
        }
        refresh()
        if smoke { verify() } else { configureLogin() }
    }

    private var loginState: String {
        switch SMAppService.mainApp.status {
        case .enabled: return "Enabled"
        case .requiresApproval: return "Requires approval"
        case .notRegistered: return "Not registered"
        case .notFound: return "App not found"
        @unknown default: return "Unknown"
        }
    }

    private func configureLogin() {
        // If the user later removes Poppy in Login Items, respect that choice.
        let prefs = UserDefaults.standard
        guard !prefs.bool(forKey:"DidConfigureLogin") else { return }
        do {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
            prefs.set(true,forKey:"DidConfigureLogin")
        } catch {
            NSLog("Poppy could not register for login: %@",error.localizedDescription)
        }
        NSLog("Poppy login item: %@",loginState)
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { refresh() }
    @objc private func suspend() { asleep = true; refresh() }
    @objc private func resume() { asleep = false; refresh() }

    @objc private func switched() {
        if !smoke { UserDefaults.standard.set(enabled,forKey:"PoppyOn") }
        refresh()
    }

    private func refresh() {
        timer?.invalidate()
        timer = nil
        status.button?.toolTip = enabled ? "Poppy is on" : "Poppy is off"
        status.button?.appearsDisabled = !enabled
        guard enabled, !asleep, let screen = NSScreen.screens.first else {
            stage.hide()
            return
        }
        let visible = screen.visibleFrame
        guard visible.width > 0 && visible.height > 0 else { return }
        if visible != area {
            area = visible
            scale = min(0.38,visible.width/900,visible.height/820)
            cursor.reset()
            lastScene = nil
            play = Playground(width:area.width/scale,height:area.height/scale)
            stage.place(in:area,scale:scale)
        }
        lastTick = ProcessInfo.processInfo.systemUptime
        render(lastScene)
    }

    @objc private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.1,max(0,now-lastTick))
        lastTick = now
        let point = NSEvent.mouseLocation
        let pointer = area.contains(point) ? pt((point.x-area.minX)/scale,(point.y-area.minY)/scale) : nil
        let frame = cursor.update(dt,pointer:pointer,stage:&play)
        sinceDraw += dt
        if sinceDraw >= 0.97/frame.fps || frame.fps != lastScene?.fps {
            sinceDraw = 0
            render(frame)
        }
    }

    private func render(_ current: Scene? = nil) {
        let scene = current ?? play.scene
        lastScene = scene
        stage.displayScene(scene,scale:scale)
        // Sample short pointer gestures even during a nap, but keep the
        // existing low redraw rate for resting poses.
        let sampleRate = max(30,scene.fps)
        if timer == nil || fps != sampleRate {
            timer?.invalidate()
            fps = sampleRate
            let timer = Timer(timeInterval:1/fps,target:self,selector:#selector(tick),userInfo:nil,repeats:true)
            timer.tolerance = 0.08/fps
            RunLoop.main.add(timer,forMode:.common)
            self.timer = timer
        }
    }

    private func verify() {
        DispatchQueue.main.asyncAfter(deadline:.now()+0.6) { [self] in
            precondition(play.clock > 0 && stage.isVisible && stage.ignoresMouseEvents)
            precondition(!stage.canBecomeKey && stage.cat.contents != nil && stage.contentView!.layer != nil)
            precondition(status.button?.window != nil && status.menu?.items.count == 3)
            cursor.reset()
            play = Playground(width:area.width/scale,height:area.height/scale)
            for _ in 0..<1100 {
                play.advance(0.1)
                autoreleasepool { render() }
                observed.insert(play.beats[0].act)
                precondition(!stage.mouse.isHidden == (play.scene.mouseX != nil))
                precondition(stage.frame.minY >= area.minY-1)
                precondition(stage.bird.isHidden == (play.scene.bird == nil))
                precondition(stage.cat.frame.maxY <= stage.frame.height + 1)
            }
            precondition(observed == Set(Act.allCases))
            play = Playground(width:area.width/scale,height:area.height/scale)
            var phases = Set<Hunt.Phase>()
            for i in 0..<420 {
                let t = CGFloat(i)/30
                let path = pt(mix(35,play.width-45,ramp(t,0.55,1.3)),245)
                let frame = cursor.update(1.0/30,pointer:path,stage:&play)
                autoreleasepool { render(frame) }
                if let action = cursor.hunt?.phase { phases.insert(action) }
                precondition(stage.cat.position.x >= 0 && stage.cat.position.x <= area.width)
                precondition(stage.cat.frame.maxY <= stage.frame.height)
            }
            precondition(phases.contains(.wiggle) && phases.contains(.leap) && phases.contains(.inspect))
            print("PASS: simulated pointer in native overlay, stalk, pounce and reaction")
            toggle.performClick(nil)
            precondition(!enabled && timer == nil && !stage.isVisible)
            toggle.performClick(nil)
            precondition(enabled && timer != nil && stage.isVisible)
            suspend()
            precondition(timer == nil && !stage.isVisible)
            resume()
            precondition(timer != nil && stage.isVisible)
            print("PASS: native status menu, all actions, click-through layer animation, switch and sleep/wake")
            NSApp.terminate(nil)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = PoppyApp()
app.delegate = delegate
app.run()
