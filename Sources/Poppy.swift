import Foundation

extension Canvas {
    func poppy(_ p: Pose) {
        let d = p.dir
        let move = p.gait + p.lift
        let bob = (abs(sin(p.stride)) * 9 + 4) * p.gait + (8 + 12*sin(p.stride)) * p.run
        let down = 51*p.crouch + 24*move + 24*p.run + 93*p.sleep - 22*p.scratch - bob
        let hipX = -10*d - d*(29*move + 34*p.sleep + 25*p.reach)
        let hipY = -48 - bob - 25*p.lift - 13*p.gait
        let neckX = d * (36*move + 19*p.reach + 41*p.sleep + 31*p.scratch + 9*p.crouch)
        let neckY = -139 + down * 0.72 - p.breath*2 - 21*p.lift + p.pitch*25
        let headX = neckX + d * (12*move + 16*p.run + 14*p.sleep - 17*p.scratch)
        let headY = -195 + down - p.breath*2.8 - 22*p.lift + p.pitch*38 + 21*p.sleep
        let frontX = neckX + d*(7 + 43*move)
        let backX = hipX - d*(39*move)
        oval(-7, -3, 76 + move*40 + p.sleep*45, 7, rgb(0x21141c,0.16*(1-p.lift)))
        tail(p, hipX, hipY)
        // Legs on the far side pass behind the body.
        if move > 0 {
            group(0,0,alpha:move) {
                leg(p, x:backX, y:hipY, rear:true, far:true)
                leg(p, x:frontX, y:neckY+37, rear:false, far:true)
            }
        }
        // The chest follows the shoulders while the haunches stay over the back feet.
        group(hipX, hipY, sx:d) {
            let nx = (neckX-hipX)*d, ny = neckY-hipY
            let bottom = 46 - 24*move - 10*p.sleep
            let body = Line(-59,0)
                .c(-59,ny*0.64-23,nx-47,ny-20,nx,ny-20)
                .c(nx+53,ny-19,nx+59,ny+42,nx+38,ny+62)
                .c(nx+31,ny+75,nx*0.46+51,bottom,nx*0.38+29,bottom)
                .q(0,bottom+3,-28,bottom)
                .q(-59,bottom,-59,0).close()
            clip(body) {
                gradient(pt(0,ny),pt(0,bottom),[dark,coal,coal])
                fill(Line(-70,-52).q(-9,-76,12,-19).l(-3,-23).q(5,-7,-10,12)
                     .q(-27,-11,-82,14),ginger)
                fill(Line(-72,-37).q(-37,-38,-24,-19).q(-48,-26,-64,0),dark)
                fill(Line(78,-59).l(37,-28).l(49,-25).l(26,-5).q(41,10,68,2),honey)
                fill(Line(-62,-24).q(-36,bottom,85,bottom-18).l(85,58).l(-67,58),shade)
                group(nx,ny,rotate:0.44*move) {
                    fill(Line(-39,-4).q(-12,-20,39,0).l(37,27).l(32,23)
                         .q(26,58,0,78).q(-8,54,-25,48).l(-23,41).q(-38,38,-39,-4),cream)
                    fill(Line(-40,-5).q(0,2,41,-5).l(37,23).q(-4,42,-39,20),shade)
                }
            }
            stroke(body,outline,3.5)
        }
        // Hind haunches fold down onto the feet when sitting.
        if move < 1 {
            group(hipX,hipY,sx:d,alpha:1-move) {
                for s: CGFloat in [-1,1] {
                    group(0,0,sx:s) {
                        if s < 0 { fill(Line(24,0).q(41,-24,56,2).q(61,40,35,43).l(24,42),ginger) }
                        stroke(Line(43,-8).q(15,-8,28,32),dark,3)
                        oval(35,37,18,10,cream,3.3)
                    }
                }
            }
        }
        if move > 0 {
            group(0,0,alpha:move) {
                leg(p, x:backX, y:hipY, rear:true, far:false)
                leg(p, x:frontX, y:neckY+37, rear:false, far:false)
            }
        }
        if move < 1 && p.scratch < 1 && p.sleep < 1 {
            group(0,0,alpha:(1-move)*(1-p.scratch)*(1-p.sleep)) {
                for s: CGFloat in [-1,1] {
                    let x = -1 + s*16 + d*59*p.sleep
                    let y = min(-35,neckY+64)
                    limb(from:pt(neckX+21*s,y), via:pt(x+s*3,-32), to:pt(x,-12),
                         color:s < 0 ? ginger : coal, far:false)
                }
            }
        }
        // Collar and free-swinging bell.
        group(neckX,neckY+19,rotate:0.12*p.swing + d*0.27*move) {
            let band = Line(-39,-5).q(-6,12,39,-6)
            stroke(band,outline,13)
            stroke(band,rgb(0x514651),7)
            for i in -2...2 {
                oval(CGFloat(i)*14,3-CGFloat(i*i),1.6,1.6,cream)
            }
            stroke(Line(-1,2).l(-1,13),outline,5)
            oval(0,15,10,10,rgb(0xffcb56),2.8)
            oval(-3,11,3,2,cream)
            stroke(Line(-9,17).q(0,20,9,17),outline,2.4)
            oval(1,18,2.6,2.6,outline)
        }
        group(headX,headY,rotate:p.tilt,sx:1+0.07*p.crouch,sy:1-0.12*p.crouch-0.08*p.sleep) {
            face(p.expression)
        }
        if p.scratch > 0 { scratching(p, neckX, neckY) }
        if p.sleep > 0 {
            group(headX,0,alpha:p.sleep) {
                for s: CGFloat in [-1,1] { paw(32*s,-12,0,false) }
            }
        }
    }

    private func tail(_ p: Pose, _ x: CGFloat, _ y: CGFloat) {
        let moving = p.gait + p.lift + p.sleep + p.scratch
        let side = p.tailSide
        let wave = 23*p.swing + 11*sin(p.time*3.8)
        let length = 135 + 18*p.gait + wave + 17*p.lift - 17*p.sleep
        let tipX = x + side*min(length, p.tailRoom - abs(x) - 16)
        let tipY = y - 73 - 17*cos(p.time*2.2) - p.gait*38 + 55*p.lift + 48*p.sleep
        let a = pt(x,y+17)
        let b = pt(x+side*91,y+37-38*moving)
        let c = pt(tipX-side*wave, tipY+86-69*p.lift-74*p.sleep)
        let end = pt(tipX,tipY)
        let line = Line(a.x,a.y).c(b.x,b.y,c.x,c.y,end.x,end.y)
        stroke(line,outline,27)
        stroke(line,coal,20)
        func point(_ u: CGFloat) -> P {
            let v = 1-u
            func coord(_ i: CGFloat, _ j: CGFloat, _ k: CGFloat, _ l: CGFloat) -> CGFloat {
                i*v*v*v + 3*j*v*v*u + 3*k*v*u*u + l*u*u*u
            }
            return pt(coord(a.x,b.x,c.x,end.x),coord(a.y,b.y,c.y,end.y))
        }
        for u: CGFloat in [0.52,0.79] {
            let left = point(u-0.025), right = point(u+0.025)
            stroke(Line(left.x,left.y).l(right.x,right.y),ginger,20)
        }
        stroke(Line(tipX,tipY).l(tipX,tipY+3),dark,20)
    }

    private func leg(_ p: Pose, x: CGFloat, y: CGFloat, rear: Bool, far: Bool) {
        let phase = p.stride + (rear ? 1.3 : 0) + (far ? .pi - 1.95*p.run : 0)
        let step = (36 + p.run*27)*cos(phase)*p.gait
        let lift = max(0,sin(phase)) * (27+21*p.run)*p.gait
        let extend = (rear ? -1.0 : 1.0) * (39*p.lift + 21*p.reach) * (far ? 0.57 : 1)
        let tx = x + p.dir*(step + extend)
        let ty = -12 - lift - (far ? 3 : 0) - p.lift*(rear ? 39 : 75) - (far ? 24*p.lift : 0) - p.pitch*(rear ? 26 : -40)
        let sx = x + p.dir*(rear ? 37 : -37)
        let bend = p.dir * (rear ? 28 : -16)
        limb(from:pt(sx,y),via:pt((sx+tx)/2+bend,(ty+y)/2),to:pt(tx,ty),
             color:rear ? ginger : coal, far:far)
    }

    private func limb(from a: P, via b: P, to c: P, color: Ink, far: Bool) {
        let path = Line(a.x,a.y).q(b.x,b.y,c.x,c.y)
        stroke(path,outline,31)
        stroke(path,far ? dark : color,25)
        if color == ginger && !far {
            let x = (a.x+2*b.x+c.x)*0.25, y = (a.y+2*b.y+c.y)*0.25
            oval(x,y,12,10,coal)
        }
        paw(c.x,c.y,0,far)
    }

    private func paw(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ far: Bool) {
        group(x,y,rotate:angle) {
            let foot = Line(-16,4).c(-17,-17,17,-17,16,4).q(16,12,0,11).q(-16,12,-16,4).close()
            shape(foot,far ? rgb(0xded1c5) : cream,3)
            for s: CGFloat in [-1,1] {
                stroke(Line(5*s,5).q(4*s,7,5*s,10),rgb(0xb4a49e),2)
            }
        }
    }

    private func scratching(_ p: Pose, _ x: CGFloat, _ y: CGFloat) {
        group(0,0,sx:p.dir,alpha:p.scratch) {
            for far in [true,false] {
                let phase = p.rake + (far ? .pi : 0)
                let pull = (1-cos(phase))/2
                let px = mix(26,146+12*sin(phase),p.scratch)
                let py = mix(-16,-207+115*pull+(far ? -10 : 0),p.scratch)
                let base = pt(x*p.dir+(far ? 24 : -13),y+65)
                let arm = Line(base.x,base.y).q(87,min(-36,py+80),px,py)
                stroke(arm,outline,35)
                stroke(arm,far ? dark : ginger,28)
                if sin(phase) > 0 {
                    for n: CGFloat in [-1,0,1] {
                        let mark = Line(px+12+n*7,py).q(179+n*7,py-26*pull,168+n*7,py-78*pull)
                        stroke(mark,rgb(0x372735,0.52),6)
                        stroke(mark,white,3)
                    }
                }
                for i: CGFloat in [-1,0,1] {
                    let claw = Line(px+5,py+i*7).q(px+18,py+i*7-6,px+24,py+i*7)
                    stroke(claw,outline,5)
                    stroke(claw,cream,2.5)
                }
                paw(px,py,0.95,false)
            }
        }
    }

    func mouse(_ clock: CGFloat, _ direction: CGFloat) {
        group(0,-2-abs(sin(clock*19))*6, sx:direction) {
            let tail = Line(-20,-15).c(-48,-39,-62,7,-83,-16+sin(clock*18)*9)
            stroke(tail,outline,6)
            stroke(tail,pink,3)
            oval(-12+9*sin(clock*19),-3,10,4,pink,2)
            oval(10-9*sin(clock*19),-3,9,4,pink,2)
            oval(12,-31,10,10,rgb(0x867f91),3)
            shape(Line(-28,-10).c(-30,-34,0,-44,30,-15).q(36,-4,6,-4).q(-23,0,-28,-10).close(),rgb(0xada2b4))
            oval(-3,-30,12,12,rgb(0xada2b4),3)
            oval(-3,-30,7,7,pink)
            oval(14,-19,4,5,outline)
            oval(15,-21,1.4,1.4,white)
            oval(31,-11,4,4,blush,2)
        }
    }
}
