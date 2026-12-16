import Foundation

enum Act: String, CaseIterable {
    case sit, blep, nap, walk, jump, scratch, chase, pounce, play, escape, climb

    var moving: Bool { self == .walk || self == .chase }
    var airborne: Bool { self == .jump || self == .pounce }
}

struct Pose {
    var expression = Expression()
    var dir: CGFloat
    var time: CGFloat
    var tailSide: CGFloat
    var tailRoom: CGFloat = 500
    var stride: CGFloat = 0
    var gait: CGFloat = 0
    var run: CGFloat = 0
    var lift: CGFloat = 0
    var reach: CGFloat = 0
    var pitch: CGFloat = 0
    var crouch: CGFloat = 0
    var sleep: CGFloat = 0
    var cling: CGFloat = 0
    var climbPhase: CGFloat = 0
    var swipe: CGFloat = 0
    var scratch: CGFloat = 0
    var tracking = false
    var stalk: CGFloat = 0
    var wiggle: CGFloat = 0
    var tailFlick: CGFloat = 0
    var affection: CGFloat = 0
    var bat: CGFloat = 0
    var focus: CGFloat = 0
    var tap: CGFloat = 0
    var peek: CGFloat = 0
    var mouseOffset: CGFloat?
    var mouseHeight: CGFloat = 0
    var mouseTurn: CGFloat = 1
    var mouseSpeed: CGFloat = 1
    var rake: CGFloat = 0
    var tilt: CGFloat = 0
    var breath: CGFloat = 0
    var swing: CGFloat = 0
    var distance: CGFloat = 0
    var height: CGFloat = 0

    // t runs from zero to one within a single action. Distances use drawing units.
    init(_ action: Act, _ t: CGFloat, clock: CGFloat, facing: CGFloat, travel: CGFloat = 0) {
        dir = facing
        tailSide = -facing
        time = clock
        breath = sin(clock*2.6)
        swing = sin(clock*2.2)
        tilt = -0.085 + sin(clock*1.6)*0.027
        expression.lookX = 0.18 * dir
        let blink = (clock+1.7).truncatingRemainder(dividingBy: 3.87)
        expression.open = 1 - pulse(blink,0,0.09,0.13,0.24)
        switch action {
        case .sit, .blep:
            let curious = pulse(t,0.09,0.26,0.61,0.82)
            tilt += dir * (action == .blep ? 0.29 : 0.17) * curious
            expression.lookX += dir * (0.72 * curious - 0.43 * pulse(t,0.71,0.78,0.89,1))
            expression.lookY = -0.7 * curious
            expression.flick = pulse(t,0.19,0.23,0.235,0.3) - pulse(t,0.27,0.3,0.31,0.37)
            if action == .blep {
                expression.tongue = pulse(t,0.19,0.28,0.72,0.8)
                expression.lookX *= 0.36
                expression.open *= 1 - pulse(t,0.63,0.68,0.72,0.78)
            }
        case .nap:
            sleep = pulse(t,0.12,0.23,0.88,0.98)
            expression.open *= 1 - pulse(t,0.025,0.065,0.91,0.95)
            expression.yawn = pulse(t,0.02,0.07,0.095,0.14)
            tilt += 0.17*expression.yawn + 0.22*sleep
            expression.flick = pulse(t,0.64,0.655,0.66,0.68)
        case .walk, .chase:
            // Integrate a trapezoidal velocity curve. Footfalls track actual distance.
            let a: CGFloat = 0.12
            let u = min(t,1-t)
            let d = (u < a ? u*u/(2*a) : u-a/2) / (1-a)
            distance = t < 0.5 ? d : 1-d
            gait = pulse(t,0,0.12,0.88,1)
            run = action == .chase ? gait : 0
            stride = distance * travel * tau / Self.strideLength(action == .chase)
            expression.lookX += dir*0.77*gait
            expression.lookY = 0.36 * gait
            expression.alert = run
            tilt += (0.1 + dir*0.08*sin(stride*2)) * gait
            if action == .chase {
                expression.open = 1
                mouseOffset = 290*ramp(t,0,0.2) + 34*sin(t*tau*3)
                mouseHeight = 42*pulse(t,0.23,0.3,0.31,0.38)
            }
        case .jump, .pounce:
            let u = unit((t-0.22)/0.58)
            let arc = 4*u*(1-u)
            distance = u
            height = min(action == .pounce ? 154 : 365, 122 + travel * 0.21)*arc
            lift = pulse(t,0.15,0.32,0.70,0.86)
            reach = lift * sin(u * .pi)
            crouch = pulse(t,0,0.14,0.15,0.23) + 0.83*pulse(t,0.76,0.85,0.86,1)
            pitch = lift * (2*u-1)
            expression.lookX += dir * 0.8 * pulse(t,0,0.18,0.85,1)
            expression.lookY = pitch - 0.6*crouch*(1-u)
            expression.alert = lift
            expression.open = 1 - pulse(t,0.78,0.82,0.85,0.91)
            tilt += dir * (0.22*pitch+0.09*lift)
            if action == .pounce {
                focus = ramp(t,0.8,1)
                // The mouse brakes and turns at the edge as Poppy lands.
                let relative = 290 + (travel+110-290)*(1-pow(1-t,2))
                mouseOffset = relative-distance*travel
                mouseTurn = 1-2*ramp(t,0.76,0.86)
                mouseSpeed = 1-ramp(t,0.68,0.88)
                expression.lookY += 0.92*focus
                expression.lookX += dir*0.65*focus
            }
        case .play:
            let first = pulse(t,0.09,0.24,0.30,0.44)
            let second = pulse(t,0.48,0.65,0.69,0.81)
            focus = 1-ramp(t,0.74,1)
            tap = first+second
            peek = pulse(t,0.25,0.44,0.51,0.63)
            mouseTurn = -1
            mouseSpeed = 0
            mouseOffset = 110 + 20*pulse(t,0.24,0.33,0.36,0.52) + 21*pulse(t,0.65,0.72,0.76,1)
            mouseHeight = 24*pulse(t,0.24,0.30,0.31,0.38) + 19*pulse(t,0.65,0.7,0.71,0.78)
            expression.open = 1-0.55*peek
            expression.lookY = 0.92
            expression.lookX = dir*0.83
            tilt += dir*(0.18*peek - 0.1*tap)
            swing = sin(clock*6.4)
        case .escape:
            let leap = unit(t/0.73)
            mouseOffset = 110-360*leap-135*ramp(t,0.73,1)
            mouseHeight = 4*384*leap*(1-leap)
            mouseTurn = -1
            let tracking = ramp(t,0.12,0.57)
            expression.lookX = dir*mix(0.83,-1,tracking)
            expression.lookY = 0.92-1.92*pulse(t,0,0.22,0.46,0.75)
            expression.alert = pulse(t,0.04,0.15,0.74,1)
            expression.open = 1
            tilt += dir*0.24*sin(t*tau)
            crouch = 0.45*pulse(t,0.12,0.33,0.41,0.64)
        case .climb:
            // The wall pose depends on the display and the bird's flight path.
            break
        case .scratch:
            scratch = pulse(t,0,0.15,0.86,1)
            rake = unit((t-0.15)/0.71) * tau * 4
            expression.open = 1 - 0.34 * scratch * (0.5 + 0.5*cos(rake*2))
            expression.lookX += 0.8*dir*scratch
            expression.lookY = 0.56*scratch
            tilt += dir*scratch*(0.16 + 0.04*sin(rake*2))
        }
    }
}

extension Pose {
    mutating func preparePounce(_ t: CGFloat) {
        // The shoulders settle first, then three quicker shuffles and a brief freeze.
        stalk = ramp(t,0,0.26)
        crouch = 0.92*stalk
        let phase = tau*(2.7*t+1.8*t*t)
        let shuffle = pulse(t,0.11,0.27,0.83,0.94)
        wiggle = sin(phase)*shuffle
        tailFlick = sin(phase-1.1)*shuffle
        expression.alert = stalk
        expression.open = 1-0.23*pulse(t,0.16,0.32,0.68,0.84)
        tilt = mix(tilt,0.028*wiggle,stalk)
    }

    // A planted paw travels backwards relative to the shoulder at exactly
    // the speed of the body. Only the airborne paw swings forwards.
    static func strideLength(_ running: Bool) -> CGFloat { running ? 314 : 158 }
    func foot(rear: Bool, far: Bool) -> (x: CGFloat, lift: CGFloat) {
        let offset = (rear ? mix(0.24,0.46,run) : 0) + (far ? mix(0.5,0.12,run) : 0)
        let phase = (stride/tau + offset).truncatingRemainder(dividingBy:1)
        let contact = mix(0.58,0.35,run)
        let span = Self.strideLength(run > 0)*contact
        if phase <= contact {
            return (span*(0.5-phase/contact)*gait,0)
        }
        let swing = (phase-contact)/(1-contact)
        return (span*(ease(swing)-0.5)*gait,(25+19*run)*sin(.pi*swing)*gait)
    }

    // Coordinates relative to the shoulder, reflected by the artist for the left wall.
    func scratchPaw(far: Bool) -> (shoulder: P, paw: P, contact: CGFloat) {
        let phase = rake + (far ? .pi : 0)
        let stroke = (1-cos(phase))/2
        let shoulder = pt(mix(far ? 14 : -14,far ? 101 : 82,scratch),mix(-77,-99,scratch))
        let x = 157 - max(0,-sin(phase))*30 - (far ? 5 : 0)
        let y = -133 + 53*stroke - (far ? 16 : 0)
        let hand = pt(mix(far ? 17 : -15,x,scratch),mix(-12,y,scratch)-20*sin(.pi*scratch))
        return (shoulder,hand,max(0,sin(phase))*scratch)
    }
}
