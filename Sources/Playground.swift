import Foundation

struct Scene {
    var pose: Pose
    var x: CGFloat
    var mouseX: CGFloat?
    var fps: Double
    var bird: Bird?
}

struct Playground {
    // Downstage coordinates are measured from the left edge of the usable screen.
    struct Beat {
        var act: Act
        var start: CGFloat
        var end: CGFloat
        var duration: CGFloat
        var facing: CGFloat
        var turn = false
    }
    let width: CGFloat
    let height: CGFloat
    private var lastClimb: CGFloat = -90
    private(set) var beats = [Beat]()
    private(set) var elapsed: CGFloat = 0
    private(set) var clock: CGFloat = 0
    private var round = 0
    private let margin: CGFloat = 181

    init(width: CGFloat, height: CGFloat = 1500) {
        self.height = max(820,height)
        self.width = max(900,width)
        append(.blep, 2.6)
        append(.walk, to:0.68)
        append(.jump, to:0.86)
        append(.walk, to:1)
        append(.scratch, 3.5)
        append(.sit,2.4)
        chase()
    }

    private mutating func append(_ act: Act, _ duration: CGFloat = 0, to fraction: CGFloat? = nil) {
        let start = beats.last?.end ?? width*0.48
        let end = fraction.map { mix(margin,width-margin,$0) } ?? start
        let previous = beats.last?.facing ?? 1
        let facing: CGFloat = end == start ? previous : end > start ? 1 : -1
        if previous != facing {
            beats.append(Beat(act:.sit,start:start,end:start,duration:0.55,facing:facing,turn:true))
        }
        let distance = abs(end-start)
        var length = duration
        switch act {
        case .walk: length = max(0.88, distance/340)
        case .jump, .pounce:
            length = max(1.06, min(1.65,0.89+distance/2100))
            if act == .pounce { length += 1.05 }
        case .chase: length = max(1.25,distance/1080)
        default: break
        }
        beats.append(Beat(act:act,start:start,end:end,duration:length,facing:facing))
    }

    private mutating func chase() {
        let right = beats.last!.end < width*0.5
        let gap = min(0.3,465/(width-2*margin))
        append(.chase, to:right ? 1-gap : gap)
        append(.pounce, to:right ? 1 : 0)
        append(.play, 2.45)
        append(.escape, 1.01 + (width-margin-385+95)/1570)
        append(.blep, 2.9)
    }

    private mutating func plan() {
        let right = beats.last!.end < width*0.5
        let edge: CGFloat = right ? 1 : 0
        let center: CGFloat = .random(in:0.37...0.63)
        let leap = min(0.3,760/(width-2*margin))
        append(.sit,.random(in:3...7))
        append(.walk,to:right ? center-leap : center+leap)
        append(.jump,to:center)
        append(round % 2 == 0 ? .nap : .blep, round % 2 == 0 ? 14 : 3)
        append(.walk,to:edge)
        append(.scratch,.random(in:3.1...4.2))
        append(.sit,.random(in:4...8))
        if round % 2 == 1 { chase() } else { append(.blep, 2.8) }
        round += 1
    }

    mutating func clockDuringHunt(_ dt: CGFloat) { clock += dt }

    mutating func resume(at x: CGFloat, facing: CGFloat) {
        // Resume from the landing point, with no jump back to the old itinerary.
        beats = [Beat(act:.sit,start:x,end:x,duration:2.5,facing:facing)]
        elapsed = 0
        let edge: CGFloat = x < width/2 ? 0 : 1
        if min(x,width-x) > margin+1 { append(.walk,to:edge) }
        if beats.last!.facing == (edge == 0 ? -1 : 1) { append(.scratch,3.4) }
        append(.sit,2.2)
        chase()
    }

    mutating func advance(_ delta: CGFloat) {
        elapsed += delta
        clock += delta
        while elapsed >= beats[0].duration {
            elapsed -= beats[0].duration
            if beats.count == 1 { plan() }
            let completed = beats.removeFirst()
            if completed.act == .scratch && clock-lastClimb > 54 {
                let peak = min(1960,(height-468)*0.83)
                let duration = max(5.5,3.8+peak/485)
                beats.insert(Beat(act:.climb,start:completed.end,end:completed.end,
                                  duration:duration,facing:completed.facing),at:0)
                lastClimb = clock
            }
        }
    }

    var scene: Scene {
        let beat = beats[0], t = elapsed/beat.duration
        let travel = abs(beat.end-beat.start)
        var pose = Pose(beat.act,t,clock:clock,facing:beat.facing,travel:travel)
        if beat.act == .pounce {
            let start = unit(elapsed/1.05)
            let flight = unit((elapsed-1.05)/(beat.duration-1.05))
            pose = Pose(.pounce,flight,clock:clock,facing:beat.facing,travel:travel)
            if start < 1 {
                pose.preparePounce(start)
                pose.expression.lookX = beat.facing
                pose.expression.lookY = 0.5
                pose.mouseSpeed = 1-ramp(start,0,0.18)
                pose.mouseTurn = 1-2*pulse(start,0.15,0.26,0.8,1)
            } else {
                pose.stalk = 1-ramp(flight,0,0.24)
                pose.crouch = max(pose.crouch,0.92*pose.stalk)
            }
        }
        if beat.act == .escape {
            if elapsed < 1.01 {
                pose = Pose(.escape,elapsed/1.01,clock:clock,facing:beat.facing)
            } else {
                pose = Pose(.escape,1,clock:clock,facing:beat.facing)
                pose.mouseOffset = -385 - (elapsed-1.01)*1570
                let settle = ramp(t,0.83,1)
                pose.expression.lookX = beat.facing*mix(-1,0.18,settle)
                pose.expression.lookY *= 1-settle
            }
        }
        let x = mix(beat.start,beat.end,pose.distance)
        if beat.turn {
            pose.tailSide = mix(beat.facing,-beat.facing,ease(t))
            pose.expression.lookX = beat.facing * (2*ease(t)-1)
            pose.crouch = 0.29*sin(.pi*t)
        }
        pose.tailRoom = pose.tailSide < 0 ? x : width-x
        let mouseX = pose.mouseOffset.map { x + $0*beat.facing }
        let fps: Double
        switch beat.act {
        case .jump,.pounce,.chase,.escape,.climb: fps = 40
        case .walk,.scratch,.play: fps = 30
        case .nap where pose.sleep == 1: fps = 8
        default: fps = beat.turn ? 24 : 14
        }
        var frame = Scene(pose:pose,x:x,mouseX:mouseX,fps:fps)
        if beat.act == .climb { frame.followBird(t,width:width,height:height) }
        return frame
    }
}
