import Foundation
import CoreGraphics
import ImageIO

func bitmap(_ w: Int, _ h: Int, draw: (Canvas)->Void) -> CGImage {
    let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,
                        space:CGColorSpace(name:CGColorSpace.sRGB)!,
                        bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x:0,y:CGFloat(h))
    ctx.scaleBy(x:1,y:-1)
    draw(Canvas(ctx))
    return ctx.makeImage()!
}

func encode(_ path: String, _ count: Int = 1, _ frame: (Int)->CGImage) throws {
    let gif = count > 1
    let data = NSMutableData()
    let dest = CGImageDestinationCreateWithData(data,(gif ? "com.compuserve.gif" : "public.png") as CFString,count,nil)!
    if gif {
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
    }
    for i in 0..<count {
        autoreleasepool {
            let props = [kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.05]] as CFDictionary
            CGImageDestinationAddImage(dest,frame(i),gif ? props : nil)
        }
    }
    precondition(CGImageDestinationFinalize(dest))
    try (data as Data).write(to:URL(fileURLWithPath:path))
}

if CommandLine.arguments.contains("--preview") {
    // A short loop drawn with the same poses as the app.
    let sequence: [(Act,Int,CGFloat)] = [
        (.blep,40,330),(.walk,45,567),(.scratch,49,567),
        (.chase,39,212),(.pounce,21,83),(.nap,72,83),(.jump,30,330)
    ]
    try encode(".build/Poppy.gif",sequence.reduce(0){$0+$1.1}) { index in
        bitmap(650,315) { c in
            c.gradient(pt(0,0),pt(0,315),[rgb(0xd4e9e5),rgb(0x9dc5c6)])
            var start: CGFloat = 330
            var local = index
            var dir: CGFloat = 1
            for (act,n,end) in sequence {
                if end != start { dir = end > start ? 1 : -1 }
                if local < n {
                    let t = CGFloat(local)/CGFloat(n), clock = CGFloat(index)/20
                    var p = Pose(act,t,clock:clock,facing:dir,travel:abs(end-start)/0.46)
                    let x = mix(start,end,p.distance)
                    p.tailRoom = (dir > 0 ? x : 650-x)/0.46
                    if act == .chase || act == .pounce {
                        let mx = act == .chase ? x-121*ramp(t,0,0.25) : start-121-180*t
                        c.group(mx,310,sx:0.46,sy:0.46) { c.mouse(clock,dir) }
                    }
                    c.group(x,310-p.height*0.46,sx:0.46,sy:0.46) { c.poppy(p) }
                    break
                }
                local -= n
                start = end
            }
        }
    }
} else {
    for size in [16,32,128,256,512] {
        for scale in 1...2 {
            let pixels = size * scale
            let suffix = scale == 2 ? "@2x" : ""
            try encode(".build/Poppy.iconset/icon_\(size)x\(size)\(suffix).png") { _ in
                bitmap(pixels,pixels) { c in
                    let k = CGFloat(pixels)/1024
                    c.group(0,0,sx:k,sy:k) {
                        let tile = CGPath(roundedRect:CGRect(x:100,y:100,width:824,height:824),
                                          cornerWidth:190,cornerHeight:190,transform:nil)
                        c.group {
                            c.g.setShadow(offset:CGSize(width:0,height:-10*k),blur:18*k,color:shade)
                            c.g.addPath(tile)
                            c.g.setFillColor(white)
                            c.g.fillPath()
                        }
                        c.g.addPath(tile)
                        c.g.clip()
                        c.gradient(pt(0,100),pt(0,924),[rgb(0xffebb5),rgb(0xff9a62)])
                        c.group(512,568,rotate:-0.09,sx:3.1,sy:3.1) { c.face(Expression()) }
                    }
                }
            }
        }
    }
}
