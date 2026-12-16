import CoreGraphics
import Foundation

typealias P = CGPoint
func pt(_ x: CGFloat, _ y: CGFloat) -> P { P(x: x, y: y) }
func mix(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
func unit(_ t: CGFloat) -> CGFloat { min(1, max(0, t)) }
func ease(_ t: CGFloat) -> CGFloat {
    let u = unit(t)
    return u * u * (3 - 2 * u)
}
func ramp(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { ease((x - a) / (b - a)) }
func pulse(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
    ramp(x, a, b) * (1 - ramp(x, c, d))
}
let tau = 2 * CGFloat.pi

// All illustration coordinates are in points, measured down from the ground line.
struct Line {
    let path = CGMutablePath()
    init(_ x: CGFloat, _ y: CGFloat) { path.move(to: pt(x, y)) }
    func l(_ x: CGFloat, _ y: CGFloat) -> Self {
        path.addLine(to: pt(x, y))
        return self
    }
    func q(_ ax: CGFloat, _ ay: CGFloat, _ x: CGFloat, _ y: CGFloat) -> Self {
        path.addQuadCurve(to: pt(x,y), control: pt(ax,ay))
        return self
    }
    func c(_ ax: CGFloat, _ ay: CGFloat, _ bx: CGFloat, _ by: CGFloat, _ x: CGFloat, _ y: CGFloat) -> Self {
        path.addCurve(to: pt(x,y), control1: pt(ax,ay), control2: pt(bx,by))
        return self
    }
    func close() -> Self { path.closeSubpath(); return self }
}

typealias Ink = CGColor
func rgb(_ n: Int, _ a: CGFloat = 1) -> Ink {
    Ink(srgbRed: CGFloat(n >> 16) / 255, green: CGFloat(n >> 8 & 255) / 255,
        blue: CGFloat(n & 255) / 255, alpha: a)
}
let outline = rgb(0x19161c), coal = rgb(0x39363c), dark = rgb(0x28252c)
let ginger = rgb(0xee984c), honey = rgb(0xffbe6c), rust = rgb(0xc76a3c)
let cream = rgb(0xfff8e9), white = rgb(0xffffff), shade = rgb(0x29182d,0.18)
let blush = rgb(0xf58e8d), pink = rgb(0xffadb0)

struct Canvas {
    let g: CGContext
    init(_ context: CGContext) {
        g = context
        g.setLineCap(.round)
        g.setLineJoin(.round)
    }
    func group(_ x: CGFloat = 0, _ y: CGFloat = 0, rotate: CGFloat = 0,
               sx: CGFloat = 1, sy: CGFloat = 1, alpha: CGFloat = 1, _ draw: () -> Void) {
        g.saveGState()
        g.translateBy(x: x, y: y)
        g.rotate(by: rotate)
        g.scaleBy(x: sx, y: sy)
        if alpha != 1 { g.setAlpha(alpha) }
        draw()
        g.restoreGState()
    }
    func clip(_ line: Line, _ draw: () -> Void) {
        g.saveGState()
        g.addPath(line.path)
        g.clip()
        draw()
        g.restoreGState()
    }
    func fill(_ line: Line, _ color: Ink) {
        g.setFillColor(color)
        g.addPath(line.path)
        g.fillPath()
    }
    func stroke(_ line: Line, _ color: Ink = outline, _ w: CGFloat = 3) {
        g.setStrokeColor(color)
        g.setLineWidth(w)
        g.addPath(line.path)
        g.strokePath()
    }
    func shape(_ line: Line, _ color: Ink, _ w: CGFloat = 3.4) {
        fill(line, color)
        stroke(line, outline, w)
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Ink, _ w: CGFloat = 0) {
        let box = CGRect(x:x-rx, y:y-ry, width:2*rx, height:2*ry)
        g.setFillColor(color)
        g.fillEllipse(in:box)
        if w > 0 {
            g.setStrokeColor(outline)
            g.setLineWidth(w)
            g.strokeEllipse(in:box)
        }
    }
    func gradient(_ a: P, _ b: P, _ colors: [Ink]) {
        let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: colors as CFArray, locations:nil)!
        g.drawLinearGradient(grad, start:a, end:b, options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
}
