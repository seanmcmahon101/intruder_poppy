import Foundation
import CoreGraphics

// Simulate different screen widths, including compact and ultra-wide desktops.
for width: CGFloat in [900, 2600, 3800, 6900, 12000] {
    var stage = Playground(width:width)
    var actions = Set<Act>()
    var last = stage.scene
    var edges = Set<CGFloat>()
    for _ in 0..<36000 {
        let scene = stage.scene
        let beat = stage.beats[0]
        actions.insert(beat.act)
        precondition(scene.x >= 180 && scene.x <= width-180)
        precondition(abs(scene.x-last.x) < 40)
        precondition(scene.pose.height >= 0 && scene.pose.height <= 365)
        precondition(beat.act.airborne || scene.pose.height == 0)
        precondition(scene.pose.expression.open >= 0 && scene.pose.expression.open <= 1)
        precondition((scene.mouseX != nil) == ([.chase,.pounce,.play,.escape].contains(beat.act)))
        if beat.act == .scratch {
            precondition(abs(scene.x - (beat.facing > 0 ? width-181 : 181)) < 0.01)
            edges.insert(beat.facing)
        }
        if beat.act == .nap && scene.pose.sleep == 1 { precondition(scene.fps == 8) }
        last = scene
        stage.advance(1.0/60)
    }
    precondition(actions == Set(Act.allCases))
    precondition(edges == [-1,1])
}
print("PASS: 50 simulated minutes, all actions, bounds, continuity and both walls")

// Rasterize into a padded transparent surface. A painted pixel outside the
// sprite window indicates the corresponding pose will clip on the desktop.
let w = 600, h = 440
let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                    space:CGColorSpace(name:CGColorSpace.sRGB)!,
                    bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
let bytes = ctx.data!.assumingMemoryBound(to:UInt8.self)
let canvas = Canvas(ctx)
for act in Act.allCases {
    for side: CGFloat in [-1,1] {
        for i in 0...35 {
            let t = CGFloat(i)/35
            ctx.clear(CGRect(x:0,y:0,width:w,height:h))
            let pose = Pose(act,t,clock:t*4.1,facing:side,travel:2350)
            canvas.group(300,16,sy:-1) { canvas.poppy(pose) }
            var painted = 0
            for y in 0..<h {
                for x in 0..<w where bytes[((h-1-y)*w+x)*4+3] > 70 {
                    precondition(x > 22 && x < 578 && y >= 11 && y < 421,"Clipped \(act) at \(t), \(x),\(y)")
                    painted += 1
                }
            }
            precondition(painted > 18000)
        }
    }
}
print("PASS: 720 rendered frames, both directions, no empty or cropped sprites")

// For every planted foot, world-space contact must stay still. During the
// recovery swing the same foot must advance in the direction of travel.
for act in [Act.walk,.chase] {
    let length = Pose.strideLength(act == .chase)
    for dir: CGFloat in [-1,1] {
        for far in [false,true] {
            for rear in [false,true] {
                var prior: (x:CGFloat,lift:CGFloat)?
                var contacts = 0, swings = 0
                for i in 0...240 {
                    var p = Pose(act,0.5,clock:0,facing:dir)
                    let fraction = CGFloat(i)/240
                    p.stride = fraction*tau
                    let foot = p.foot(rear:rear,far:far)
                    let x = dir*(length*fraction+foot.x)
                    if let previous = prior {
                        if foot.lift == 0 && previous.lift == 0 {
                            precondition(abs(x-previous.x) < 0.001)
                            contacts += 1
                        } else if foot.lift > 0 && previous.lift > 0 {
                            precondition((x-previous.x)*dir > 0)
                            swings += 1
                        }
                    }
                    prior = (x,foot.lift)
                }
                precondition(contacts > 60 && swings > 60)
            }
        }
    }
}
print("PASS: paw direction and ground contact for every leg at both speeds")

for i in 0...300 {
    let t = CGFloat(i)/300
    let p = Pose(.scratch,t,clock:t*3.5,facing:1)
    for far in [false,true] {
        let (shoulder,hand,pressure) = p.scratchPaw(far:far)
        precondition(hypot(hand.x-shoulder.x,hand.y-shoulder.y) < 88)
        if pressure > 0.5 { precondition(hand.x >= 152 && hand.x <= 158) }
    }
}
for t: CGFloat in [0.24,0.65] {
    let p = Pose(.play,t,clock:t*2.45,facing:1)
    precondition(p.tap == 1 && abs(p.mouseOffset! - (15+20*p.focus+57*p.tap)) <= 20)
}
let airborne = Pose(.escape,0.365,clock:0.3,facing:1)
precondition(airborne.mouseHeight > 330 && airborne.expression.lookY < -0.8)
print("PASS: compact wall strokes, two paw taps and eyes tracking the mouse")

// Supply pointer positions to the simulation, never to the user's mouse.
do {
    var stage = Playground(width:3200)
    var cursor = CursorPlay()
    let center = stage.scene.x
    for i in 0..<600 {
        _ = cursor.update(1.0/30,pointer:pt(1200,1000),stage:&stage)
        precondition(cursor.hunt == nil,"A stationary pointer started a hunt at frame \(i)")
    }
    stage = Playground(width:3200)
    cursor.reset()
    var love = false, tapped = false
    for i in 0..<90 {
        let point = i < 55 ? pt(center+68*sin(CGFloat(i)*0.32),207) : pt(center-140+CGFloat(i-55)*4,40)
        let pose = cursor.update(1.0/30,pointer:point,stage:&stage).pose
        if pose.affection > 0 && pose.expression.open < 0.1 { love = true }
        if pose.bat < -0.75 { tapped = true }
    }
    precondition(love && tapped)
}
print("PASS: ignores a resting pointer, enjoys head strokes and bats at a low cursor")

for width: CGFloat in [900,2800,5900,12000] {
    for direction: CGFloat in [-1,1] {
        var stage = Playground(width:width)
        var cursor = CursorPlay()
        var last = stage.scene.x
        var phases = Set<Hunt.Phase>()
        var positive = false, negative = false
        var completed = false
        var reversed = false
        var maxRun: CGFloat = 0
        var t: CGFloat = 0
        var dt: CGFloat = 1/14
        let target = direction > 0 ? width-62 : 62
        while t < 16 {
            t += dt
            let start = direction > 0 ? 10 : width-10
            let tx = mix(start,target,ramp(t,0.45,1.15))
            let pointer = pt(reversed ? width-tx : tx,260)
            let scene = cursor.update(dt,pointer:pointer,stage:&stage)
            precondition(scene.x >= 180 && scene.x <= width-180)
            precondition(abs(scene.x-last) <= 1700*dt+1,"Position jump at \(t)")
            last = scene.x
            if let hunt = cursor.hunt {
                precondition(scene.mouseX == nil)
                phases.insert(hunt.phase)
                if hunt.phase == .sprint && width == 5900 && t > 1.42 { reversed = true }
                maxRun = max(maxRun,scene.pose.run)
                if scene.pose.wiggle > 0.7 { positive = true }
                if scene.pose.wiggle < -0.7 { negative = true }
            } else if !phases.isEmpty {
                precondition(abs(stage.scene.x-scene.x) < 1)
                precondition(scene.pose.height == 0)
                completed = true
                break
            }
            dt = 1/scene.fps
        }
        precondition(completed && phases.contains(.wiggle) && phases.contains(.leap) && phases.contains(.inspect))
        precondition(positive && negative)
        if width > 900 { precondition(maxRun > 0.9) }
        if width < 12000 { precondition(abs(last-(reversed ? width-target : target)) < 210) }
    }
}
print("PASS: pointer pursuit, turns, hip wiggles, bounded jumps and continuous landings")
