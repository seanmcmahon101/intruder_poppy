import Foundation

enum Act: String, CaseIterable {
    case sit, blep, nap, walk, jump, scratch, chase, pounce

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
    var scratch: CGFloat = 0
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
            stride = distance * travel * tau / (action == .chase ? 380 : 211)
            expression.lookX += dir*0.77*gait
            expression.lookY = 0.36 * gait
            expression.alert = run
            tilt += (0.1 + dir*0.08*sin(stride*2)) * gait
            if action == .chase { expression.open = 1 }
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
        case .scratch:
            scratch = pulse(t,0,0.15,0.86,1)
            rake = unit((t-0.15)/0.71) * tau * 4
            expression.open = 1 - 0.34 * scratch * (0.5 + 0.5*cos(rake*2))
            expression.lookX += 0.8*dir*scratch
            expression.lookY = -0.44*scratch
            tilt += dir*scratch*(0.16 + 0.04*sin(rake*2))
        }
    }
}
