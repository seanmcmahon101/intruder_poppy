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
    var stage = Playground(width:650/0.46)
    let frames = Int(stage.beats.map(\.duration).reduce(0,+)*20)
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
