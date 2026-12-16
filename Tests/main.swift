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
        precondition((scene.mouseX != nil) == (beat.act == .chase || beat.act == .pounce))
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
print("PASS: 576 rendered frames, both directions, no empty or cropped sprites")
