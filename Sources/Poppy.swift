import Foundation

extension Canvas {
    func poppy(_ p: Pose) {
        let d = p.dir
        let move = p.gait + p.lift
        let bob = (4 - 4*cos(2*p.stride)) * p.gait + (8 - 9*cos(2*p.stride)) * p.run
        let down = 51*p.crouch + 24*move + 24*p.run + 93*p.sleep - 19*p.scratch - bob
                 + 41*p.focus + 23*p.peek + 4*sin(2*p.rake)*p.scratch
        let hipX = d*23*p.cling - 10*d - d*(29*move + 34*p.sleep + 25*p.reach - 52*p.scratch + 69*p.stalk + 19*p.wiggle)
        let hipY = -48 - 13*p.cling - bob - 25*p.lift - 13*p.gait - 27*p.stalk - 6*abs(p.wiggle)
        let neckX = d * (16*p.cling + 36*move + 19*p.reach + 41*p.sleep + 74*p.scratch + 9*p.crouch + 27*p.focus + 25*p.stalk)
        let neckY = -139 + down * 0.72 - p.breath*2 - 21*p.lift + p.pitch*25
        let headX = neckX + d * (-12*p.cling + 12*move + 16*p.run + 14*p.sleep - 45*p.scratch + 11*p.focus + 14*p.stalk)
        let headY = -195 + down - p.breath*2.8 - 22*p.lift + p.pitch*38 + 21*p.sleep + 26*p.stalk
        let frontX = neckX + d*(6 + 17*move)
        let backX = hipX - d*(15*move)
        oval(d*(42*p.scratch-7-21*p.stalk), -3, 76 + move*40 + p.sleep*45 + 40*p.stalk, 7, rgb(0x21141c,0.16*(1-p.lift)*(1-p.cling)))
        tail(p, hipX, hipY)
        if p.cling > 0 {
            group(sx:d) {
                climbing(p,rear:true,far:true)
                climbing(p,rear:false,far:true)
            }
        }
        // Interpolate each paw from its seated position without cross-fading legs.
        if move > 0 {
            leg(p,x:backX,y:hipY,rear:true,far:true)
            if move >= 0.58 { leg(p,x:frontX,y:neckY+37,rear:false,far:true) }
        }
        if p.stalk > 0 {
            for s: CGFloat in [-1,1] {
                let legX = d*(-10-69*p.stalk+35*s)
                let bounce = max(0,s*p.wiggle)
                let foot = pt(legX+d*5*bounce,-12-10*bounce)
                limb(from:pt(hipX+28*d*s,hipY+9),via:pt(legX-8*d,-41),to:foot,
                     color:coal,far:s > 0)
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
        if move < 1 && p.cling == 0 {
            group(hipX,hipY,sx:d,alpha:1-move) {
                for s: CGFloat in [-1,1] {
                    group(0,0,sx:s) {
                        if s < 0 { fill(Line(24,0).q(41,-24,56,2).q(61,40,35,43).l(24,42),ginger) }
                        stroke(Line(43,-8).q(15,-8,28,32),dark,3)
                        if move == 0 && p.stalk == 0 { oval(35,37,18,10,cream,3.3) }
                    }
                }
            }
        }
        if move > 0 {
            if move < 0.58 { leg(p,x:frontX,y:neckY+37,rear:false,far:true) }
            leg(p,x:backX,y:hipY,rear:true,far:false)
            leg(p,x:frontX,y:neckY+37,rear:false,far:false)
        }
        if move == 0 && p.scratch == 0 && p.sleep < 1 {
            group(0,0,alpha:(1-move)*(1-p.scratch)*(1-p.sleep)) {
                for s: CGFloat in [-1,1] {
                    let active = s == d
                    let lift = max(0,s*p.bat)
                    let x = -1 + s*16 + d*(59*p.sleep + 20*p.focus + (active ? 57*p.tap : 0))
                          + d*50*p.stalk + s*65*lift
                    let pawY = -12 - (active ? 32*p.tap + 20*sin(p.tap * .pi) : 0) - 85*lift
                    let y = min(-35,neckY+64)
                    limb(from:pt(neckX+21*s,y), via:pt((x+neckX)/2+s*14,pawY-18+48*lift), to:pt(x,pawY),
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
        if p.affection > 0 {
            let t = p.affection
            let r = 0.92*pulse(t,0,0.16,0.73,1)
            if r > 0 {
                group(50*sin(t*4),-286-76*t,rotate:-0.17,sx:r,sy:r,alpha:r) {
                    let heart = Line(0,17).c(-38,-5,-11,-25,0,-10).c(11,-25,38,-5,0,17).close()
                    shape(heart,rgb(0xff7183),2.8)
                    oval(-9,-8,3.8,2.2,cream)
                }
            }
        }
        if p.cling > 0 {
            group(sx:d) {
                climbing(p,rear:true,far:false)
                climbing(p,rear:false,far:false)
            }
        } else if p.scratch > 0 { scratching(p) }
        if p.sleep > 0 {
            group(headX,0,alpha:p.sleep) {
                for s: CGFloat in [-1,1] { paw(32*s,-12,0,false) }
            }
        }
    }

    private func tail(_ p: Pose, _ x: CGFloat, _ y: CGFloat) {
        let moving = p.gait + p.lift + p.sleep + p.scratch + p.stalk
        let side = p.tailSide
        let wave = mix(23*p.swing + 11*sin(p.time*3.8), 12*sin(p.stride),p.gait)
        let length = 135 + 18*p.gait + wave + 17*p.lift - 17*p.sleep - 39*p.stalk + 36*p.tailFlick
        let tipX = x + side*min(length, p.tailRoom - abs(x) - 16, 256-abs(x))
        let tipY = min(-19,y - 73 - 17*mix(cos(p.time*2.2),cos(p.stride),p.gait) - p.gait*38 + 55*p.lift + 48*p.sleep - 58*p.stalk - 20*p.tailFlick + 88*p.cling)
        let a = pt(x,y+17)
        let b = pt(x+side*91,y+37-38*moving)
        let c = pt(tipX-side*wave, tipY+86-69*p.lift-74*p.sleep-50*p.stalk-135*p.cling)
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
        let (step,lift) = p.foot(rear:rear,far:far)
        let extend = (rear ? -1.0 : 1.0) * (63*p.lift + 21*p.reach) * (far ? 0.57 : 1)
        let move = p.gait+p.lift
        let side = (far ? -1 : 1) * p.dir * (rear ? -1 : 1)
        let restX = rear ? -10*p.dir+35*side : -1+16*side
        let tx = mix(restX,x,move) + p.dir*(step+extend)
        let ty = -12 - lift - (far ? 3*move : 0) - p.lift*(rear ? 39 : 75)
                 - (far ? 24*p.lift : 0) - p.pitch*(rear ? 26 : -40)
        let sx = mix(rear ? restX : 21*side,x+p.dir*(rear ? 16 : -15),move)
        let sy = mix(rear ? -28 : -75,y,move)
        let bend = p.dir * (rear ? 18+0.25*lift : -11-0.38*lift)*move
        limb(from:pt(sx,sy),via:pt((sx+tx)/2+bend,(ty+sy)/2),to:pt(tx,ty),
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

    private func climbing(_ p: Pose, rear: Bool, far: Bool) {
        // Opposite front and back paws grip together. Each planted paw
        // travels down in local coordinates as the body climbs past it.
        let side: CGFloat = far ? 1 : -1
        let phase = (p.climbPhase/tau + (rear == far ? 0.5 : 0)).truncatingRemainder(dividingBy:1)
        let swing = unit((phase-0.5)*2)
        let step = 172*(phase-ease(swing))-43
        let reach = !rear && !far ? p.swipe : 0
        let anchor = rear ? pt(77+17*side,-56) : pt(100+11*side,-132)
        let x = mix(rear ? -10+35*side : side*16,164-23*sin(.pi*swing),p.cling)
        let target = (rear ? -60 : -164) + step + side*6
        let y = mix(-12,min(-18,target),p.cling)-max(0,target+215)*reach
        let elbow = pt((anchor.x+x)/2-17,(anchor.y+y)/2+(rear ? -21 : 19))
        let start = pt(mix(side*18,anchor.x,p.cling),mix(rear ? -32 : -75,anchor.y,p.cling))
        let path = Line(start.x,start.y).q(mix(start.x,elbow.x,p.cling),mix(-38,elbow.y,p.cling),x,y)
        stroke(path,outline,34)
        stroke(path,far ? dark : (rear ? coal : ginger),27)
        paw(x,y,-1.4*p.cling,far)
    }

    private func scratching(_ p: Pose) {
        group(0,0,sx:p.dir) {
            for far in [true,false] {
                let (shoulder, hand, pressure) = p.scratchPaw(far:far)
                let bend = 16 + 10*(1-pressure)
                let elbow = pt((shoulder.x+hand.x)/2-4,(shoulder.y+hand.y)/2+bend)
                let arm = Line(shoulder.x,shoulder.y).q(elbow.x,elbow.y,hand.x,hand.y)
                stroke(arm,outline,35)
                stroke(arm,far ? dark : ginger,28)
                if pressure > 0 {
                    group(hand.x,hand.y,alpha:pressure) {
                        for n: CGFloat in [-1,0,1] {
                            let mark = Line(14+n*6,1).q(19+n*6,-19,17+n*6,-41)
                            stroke(mark,rgb(0x372735,0.55),6)
                            stroke(mark,white,3)
                            let claw = Line(6,n*7).q(18,n*7-5,23,n*7)
                            stroke(claw,outline,4.5)
                            stroke(claw,cream,2.3)
                        }
                    }
                }
                paw(hand.x,hand.y,-1.28*p.scratch,far)
            }
        }
    }

    func mouse(_ pose: Pose) {
        let clock = pose.time
        let speed = pose.mouseSpeed
        let turn = pose.mouseTurn >= 0 ? max(0.12,pose.mouseTurn) : min(-0.12,pose.mouseTurn)
        group(0,-2-abs(sin(clock*19))*6*speed, sx:pose.dir*turn) {
            let tail = Line(-20,-15).c(-48,-39,-62,7,-83,-16+sin(clock*18)*9)
            stroke(tail,outline,6)
            stroke(tail,pink,3)
            oval(-12+9*sin(clock*19)*speed,-3,10,4,pink,2)
            oval(10-9*sin(clock*19)*speed,-3,9,4,pink,2)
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
