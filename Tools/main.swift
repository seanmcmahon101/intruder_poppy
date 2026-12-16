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
    // Use an artificial pointer in the demo, independent of the real desktop.
    var demo = Playground(width:1850)
    var cursor = CursorPlay()
    try encode(".build/Cursor.gif",160) { i in
        let t = CGFloat(i)/20
        let pet = 888+70*sin(t*7)*pulse(t,0,0.1,0.5,0.9)
        let x = mix(pet,1730,ramp(t,1.9,2.32))-1300*ramp(t,2.82,3.36)
        let y = 234-45*ramp(t,2.1,3.8)+520*ramp(t,5.1,5.35)
        let scene = cursor.update(0.05,pointer:pt(x,y),stage:&demo)
        return bitmap(740,310) { c in
            c.gradient(pt(0,0),pt(0,310),[rgb(0xd4e9e5),rgb(0x9dc5c6)])
            c.group(scene.x*0.4,306-scene.pose.height*0.4,sx:0.4,sy:0.4) { c.poppy(scene.pose) }
            c.group(x*0.4,306-y*0.4) {
                let arrow = Line(0,0).l(0,20).l(5,15).l(9,23).l(13,21).l(9,13).l(16,13).close()
                c.stroke(arrow,white,3.2)
                c.fill(arrow,outline)
            }
        }
    }
    // A short loop drawn with the same poses as the app.
    try encode(".build/Bird.gif",125) { i in
        let t = CGFloat(i)/124
        var frame = Scene(pose:Pose(.climb,t,clock:t*6.25,facing:1),x:719,mouseX:nil,fps:40)
        frame.followBird(t,width:900,height:1280)
        return bitmap(396,566) { c in
            c.gradient(pt(0,0),pt(0,566),[rgb(0xd4e9e5),rgb(0x9dc5c6)])
            c.group(frame.x*0.44,562-frame.pose.height*0.44,sx:0.44,sy:0.44) { c.poppy(frame.pose) }
            if let b = frame.bird {
                c.group(b.point.x*0.44,562-b.point.y*0.44,sx:0.44,sy:0.44) { c.robin(b) }
            }
        }
    }
    var stage = Playground(width:650/0.46,height:820)
    let frames = Int((stage.beats.map(\.duration).reduce(0,+)+5.5)*20)
    try encode(".build/Poppy.gif",frames) { _ in
        let scene = stage.scene
        stage.advance(0.05)
        return bitmap(650,375) { c in
            c.gradient(pt(0,0),pt(0,375),[rgb(0xd4e9e5),rgb(0x9dc5c6)])
            let p = scene.pose
            func drawMouse() {
                if let mx = scene.mouseX {
                    c.group(mx*0.46,371-p.mouseHeight*0.46,sx:0.46,sy:0.46) { c.mouse(p) }
                }
            }
            if p.mouseHeight <= 80 { drawMouse() }
            c.group(scene.x*0.46,371-p.height*0.46,sx:0.46,sy:0.46) { c.poppy(p) }
            if p.mouseHeight > 80 { drawMouse() }
            if let b = scene.bird {
                c.group(b.point.x*0.46,371-b.point.y*0.46,sx:0.46,sy:0.46) { c.robin(b) }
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
