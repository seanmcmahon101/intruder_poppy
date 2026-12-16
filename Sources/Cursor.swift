import Foundation

// Track short reversals, not absolute speed alone. A single pass across the
// desktop can attract attention without interrupting the current activity.
private struct Tease {
    private var anchor: P?
    private var axis = P.zero
    private var peak: CGFloat = 0
    private var age: CGFloat = 0
    private var turns = 0

    mutating func sample(_ point: P?, near scene: Scene, dt: CGFloat) -> Bool {
        guard let point, abs(point.x-scene.x) < 500,
              abs(point.y-scene.pose.height-175) < 390 else {
            self = Tease()
            return false
        }
        age += dt
        guard let origin = anchor, age < 0.37 else {
            self = Tease()
            anchor = point
            return false
        }
        let dx = point.x-origin.x, dy = point.y-origin.y
        let length = hypot(dx,dy)
        if peak == 0 {
            guard length >= 24 else { return false }
            axis = pt(dx/length,dy/length)
            peak = length
            return false
        }
        let along = dx*axis.x+dy*axis.y
        peak = max(peak,along)
        guard peak-along >= 24 else { return false }
        let speed = (peak+peak-along)/max(0.01,age)
        turns += 1
        let onHead = abs(point.x-scene.x) < 110 && abs(point.y-scene.pose.height-190) < 95
        // A gentle rub on the forehead still earns a heart. Rapid teasing
        // over her face is an invitation to play, even during a head scratch.
        if (!onHead && speed > 210) || (turns >= 2 && speed > 610) {
            self = Tease()
            return true
        }
        anchor = pt(origin.x+peak*axis.x,origin.y+peak*axis.y)
        axis = pt(-axis.x,-axis.y)
        peak -= along
        age = 0
        return false
    }
}

// Positive y is distance above the floor in drawing units. Only the current
// pointer sample and a few short-lived movement estimates are needed.
struct CursorPlay {
    private var tease = Tease()
    private var lastHuntFrame: Scene?
    private var previous: P?
    private var interest: CGFloat = 0
    private var nearMotion: CGFloat = 0
    private var attention: CGFloat = 0
    private var resting: CGFloat = 0
    private var cooldown: CGFloat = 0
    private var stroke: CGFloat = 0
    private var response: CGFloat = 0
    private var swat: CGFloat = 0
    private var swatSide: CGFloat = 1
    private var gaze = P.zero
    private(set) var hunt: Hunt?

    mutating func reset() { self = CursorPlay() }

    mutating func update(_ dt: CGFloat, pointer: P?, stage: inout Playground) -> Scene {
        let base = stage.scene
        let width = stage.width
        let current = lastHuntFrame ?? base
        if tease.sample(pointer,near:current,dt:dt), let pointer {
            if hunt == nil || hunt?.phase == .inspect || hunt?.phase == .sprint {
                hunt = Hunt(start:current,target:pointer,teased:true)
            } else if hunt?.phase == .leap {
                hunt?.repeatOnLanding = true
            }
        }
        if var active = hunt {
            let result = active.step(dt, pointer: pointer, clock:stage.clock, width:width)
            lastHuntFrame = result
            stage.clockDuringHunt(dt)
            if active.finished {
                stage.resume(at:active.x, facing:active.dir)
                reset()
                cooldown = 6
                resting = .random(in:23...38)
            } else {
                hunt = active
            }
            return result
        }
        cooldown = max(0,cooldown-dt)
        resting = max(0,resting-dt)
        interest *= exp(-1.35*dt)
        nearMotion *= exp(-2*dt)
        stroke *= exp(-2.6*dt)
        response = max(0,response-dt)
        swat = max(0,swat-dt)
        attention = max(0,attention-dt)
        let beat = stage.beats[0]
        let idle = !beat.turn && (beat.act == .sit || beat.act == .blep)
        let napping = base.pose.sleep == 1
        let watching = idle || beat.act == .walk || napping
        defer { previous = pointer }
        if let point = pointer {
            let dx = point.x-base.x-(napping ? 55*beat.facing : 0)
            let height = point.y-(napping ? 81 : 185)
            let dist = hypot(dx,height)
            let speed = previous.map { hypot(point.x-$0.x,point.y-$0.y)/max(0.001,dt) } ?? 0
            let motion = min(speed,3800)*dt
            let head = abs(dx) < 108 && abs(height) < 98
            if speed > 15 || dist < 230 { attention = 2.3 }
            if speed > 60 {
                interest += motion
                if point.y < 670 { nearMotion += motion }
            }
            if (idle || napping) && head && speed < 1550 && response == 0 {
                stroke += motion
                if stroke > 60 && swat == 0 {
                    response = 1.5
                    stroke = 0
                    interest = 0
                    nearMotion = 0
                }
            } else if idle && !head && abs(dx) < 169 && point.y < 145 &&
                        speed > 55 && speed < 2000 && swat == 0 && response == 0 {
                swatSide = dx < 0 ? -1 : 1
                swat = 1.25
            }
            if attention > 0 {
                let length = max(110,dist)
                let smooth = 1-exp(-14*dt)
                gaze.x = mix(gaze.x,dx/length,smooth)
                gaze.y = mix(gaze.y,-height/length,smooth)
            }
            // A broad sweep is interesting occasionally. Teasing along the
            // bottom edge can coax her to play again after a shorter rest.
            let tempted = (nearMotion > 350 && point.y < 670) || (interest > 900 && resting == 0)
            let ready = idle || (beat.act == .walk && stage.elapsed > 0.22) || (napping && nearMotion > 620)
            if ready && cooldown == 0 && response == 0 && swat < 0.69 && tempted &&
                !head && abs(dx) > 125 && stage.clock > 0.5 {
                hunt = Hunt(start:base,target:point)
                return base
            }
        } else {
            interest = 0
            nearMotion = 0
            attention = 0
        }
        // Hold the sitting pose for a short interaction, then let the itinerary continue.
        if (idle || napping) && (response > 0.15 || swat > 0.58) {
            stage.clockDuringHunt(dt)
        } else {
            stage.advance(dt)
        }
        var result = stage.scene
        guard watching && !stage.beats[0].turn && stage.beats[0].act == beat.act else { return result }
        if attention > 0 {
            let weight = ramp(attention,0,0.65)
            result.pose.expression.lookX = mix(result.pose.expression.lookX,gaze.x,weight)
            result.pose.expression.lookY = mix(result.pose.expression.lookY,gaze.y,weight)
            if !napping { result.pose.tilt += 0.13*gaze.x*weight }
            result.pose.tracking = true
        }
        if (idle || napping) && response > 0 {
            let t = 1-response/1.5
            let lean = pulse(t,0,0.15,0.7,1)
            result.pose.affection = t
            result.pose.expression.open *= 1-lean
            result.pose.expression.tongue *= 1-lean
            result.pose.tilt += 0.16*lean*sin(t*tau)
            result.pose.expression.flick = 0.45*sin(t*tau*2)*lean
            result.fps = 24
        } else if idle && swat > 0.58 {
            let t = (1.25-swat)/0.67
            result.pose.bat = swatSide*pulse(t,0,0.36,0.5,1)
            result.pose.expression.alert = abs(result.pose.bat)
            result.fps = 30
        }
        return result
    }
}

struct Hunt {
    enum Phase { case notice, sprint, wiggle, leap, inspect }
    private(set) var phase = Phase.notice
    private(set) var x: CGFloat
    private(set) var dir: CGFloat
    private(set) var finished = false
    private var age: CGFloat = 0
    private var elapsed: CGFloat = 0
    private var target: P
    private var speed: CGFloat = 0
    private var distance: CGFloat = 0
    private var launch: CGFloat = 0
    private var landing: CGFloat = 0
    private var arc: CGFloat = 0
    private var tail: CGFloat
    private var caught = false
    private var turns = 0
    private let initial: Pose
    private let teased: Bool
    var repeatOnLanding = false

    init(start: Scene, target: P, teased: Bool = false) {
        self.teased = teased
        initial = start.pose
        x = start.x
        dir = target.x >= start.x ? 1 : -1
        tail = start.pose.tailSide
        self.target = target
    }

    private mutating func enter(_ next: Phase) {
        elapsed = 0
        phase = next
    }

    mutating func step(_ dt: CGFloat, pointer: P?, clock: CGFloat, width: CGFloat) -> Scene {
        elapsed += dt
        age += dt
        if let point = pointer { target = point }
        let dx = target.x-x
        let goal = min(width-181,max(181,target.x-dir*95))
        var pose = Pose(.sit,0,clock:clock,facing:dir)
        switch phase {
        case .notice:
            // Settle interrupted poses onto the ground before pushing off.
            let settle = max(teased ? 0.14 : 0.30,min(0.82,sqrt(initial.height/2500)))
            let u = unit(elapsed/settle)
            let keep = 1-ease(u)
            pose.height = initial.height*keep
            pose.scratch = initial.scratch*keep
            pose.cling = initial.cling*keep
            pose.climbPhase = initial.climbPhase
            pose.rake = initial.rake
            pose.run = initial.run*keep
            pose.focus = initial.focus*keep
            pose.tap = initial.tap*keep
            pose.stalk = initial.stalk*keep
            pose.lift = initial.lift*keep
            pose.reach = initial.reach*keep
            pose.pitch = initial.pitch*keep
            pose.tilt = mix(pose.tilt,initial.tilt,keep)
            pose.dir = initial.dir
            pose.crouch = 0.39*sin(.pi*u)
            pose.sleep = initial.sleep*(1-ease(u))
            pose.expression.open = mix(initial.expression.open,1,ease(u))
            pose.expression.flick = dir*sin(.pi*u)
            pose.gait = initial.gait*(1-ease(u))
            pose.stride = initial.stride
            if u == 1 {
                dir = dx >= 0 ? 1 : -1
                enter(abs(dx) > 620 ? .sprint : .wiggle)
            }
        case .sprint:
            // Accelerate and brake before changing direction. Don't teleport to a new target.
            let remaining = (goal-x)*dir
            let desired = min(1550,sqrt(max(0,2*4900*(remaining-285))))
            speed += max(-4900*dt,min(4800*dt,desired-speed))
            let before = x
            x = max(181,min(width-181,x+dir*speed*dt))
            distance += abs(x-before)
            pose.stride = distance*tau/Pose.strideLength(true)
            pose.gait = unit(speed/710)
            pose.run = pose.gait
            pose.tilt += dir*0.065*sin(pose.stride*2)
            if (speed < 25 && remaining < 330) || elapsed > 4.8 {
                if dx*dir < -380 && turns < 2 && age < 5 {
                    turns += 1
                    dir = -dir
                    speed = 0
                } else { enter(.wiggle) }
            }
        case .wiggle:
            let t = unit(elapsed/(teased ? 0.76 : 1.08))
            pose.preparePounce(t)
            if abs(dx) > 820 && age < 5.1 {
                pose.stalk *= 1-ramp(t,0.80,1)
                pose.crouch *= 1-ramp(t,0.80,1)
            }
            if t == 1 {
                if abs(dx) > 820 && age < 5.1 {
                    dir = dx > 0 ? 1 : -1
                    speed = 0
                    enter(.sprint)
                } else {
                    launch = x
                    dir = dx >= 0 ? 1 : -1
                    landing = max(181,min(width-181,x+dir*min(680,max(0,abs(dx)-86))))
                    arc = max(72,min(338,target.y-100))
                    enter(.leap)
                }
            }
        case .leap:
            let t = unit(elapsed/0.82)
            pose = Pose(.jump,0.14+0.86*t,clock:clock,facing:dir)
            pose.stalk = 1-ramp(t,0,0.17)
            x = mix(launch,landing,pose.distance)
            pose.height = arc*4*pose.distance*(1-pose.distance)
            if let point = pointer, hypot(point.x-x-105*dir,point.y-pose.height-65) < 130 {
                caught = true
            }
            if t == 1 {
                if repeatOnLanding {
                    repeatOnLanding = false
                    caught = false
                    dir = dx >= 0 ? 1 : -1
                    enter(.wiggle)
                } else { enter(.inspect) }
            }
        case .inspect:
            let t = unit(elapsed/1.45)
            pose.bat = dir*pulse(t,0,0.15,0.23,0.39)
            pose.tilt += dir*0.32*pulse(t,0.24,0.43,0.76,1)
            if caught {
                pose.expression.open *= 1-pulse(t,0.35,0.48,0.64,0.8)
            } else {
                pose.expression.tongue = pulse(t,0.4,0.48,0.75,0.88)
            }
            if t == 1 { finished = true }
        }
        tail = mix(tail,-dir,1-exp(-dt*12))
        pose.tailSide = tail
        pose.tailRoom = tail < 0 ? x : width-x
        let dy = target.y-pose.height-170
        let length = max(90,hypot(target.x-x,dy))
        pose.expression.lookX = (target.x-x)/length
        pose.expression.lookY = -dy/length
        pose.expression.alert = phase == .inspect ? 0 : 1
        pose.tracking = true
        return Scene(pose:pose,x:x,mouseX:nil,fps:phase == .inspect ? 24 : 40)
    }
}
