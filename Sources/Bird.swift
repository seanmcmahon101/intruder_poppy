import Foundation

struct Bird {
    let point: P
    let facing: CGFloat
    let flap: CGFloat
    let tilt: CGFloat
}

extension Scene {
    // A robin flutters in, leads Poppy up the wall and darts away just as
    // she takes a swipe. The return slide ends in a soft landing.
    mutating func followBird(_ t: CGFloat, width: CGFloat, height: CGFloat) {
        let d = pose.dir
        let wall = d > 0 ? width : 0
        let top = min(1960,(height-468)*0.83)
        let climb = ramp(t,0.18,0.62)
        let slide = ramp(t,0.76,0.94)
        let ascent = top*climb
        pose.height = ascent*(1-slide)
        pose.cling = pulse(t,0.105,0.18,0.91,0.975)
        pose.scratch = pose.cling
        pose.climbPhase = ascent*tau/172
        pose.swipe = pulse(t,0.595,0.65,0.68,0.746)
        pose.crouch = 0.83*pulse(t,0.918,0.95,0.957,1)
        pose.expression.alert = pulse(t,0.012,0.09,0.87,0.96)
        pose.expression.open = 1-pulse(t,0.905,0.94,0.955,0.98)
        let approach = ramp(t,0,0.16)
        let escape = ramp(t,0.655,0.92)
        let bob = sin(t*tau*7)
        let gap = 98 + 31*sin(t*tau*3) + (1-approach)*(width+40) + escape*(width+40)
        let by = 384 + top*ramp(t,0.115,0.595) + 19*bob + escape*36
        let bx = wall-d*gap
        if bx > -84 && bx < width+84 {
            let facing = t < 0.145 ? d : -d
            bird = Bird(point:pt(bx,by),facing:facing,flap:sin(pose.time*tau*5.5),
                        tilt:0.13*bob-0.24*sin(escape * .pi))
        }
        let dx = bx-x, dy = by-pose.height-205
        let length = max(1,hypot(dx,dy))
        let look = pulse(t,0,0.07,0.8,0.96)
        pose.expression.lookX = mix(0.18*d,dx/length,look)
        pose.expression.lookY = -dy/length*look
        pose.tilt += look*(-0.22*d + 0.05*sin(pose.climbPhase)) + 0.3*d*escape*look
    }
}

extension Canvas {
    func robin(_ bird: Bird) {
        group(0,0,sx:bird.facing) {
            group(0,0,rotate:bird.tilt) {
                let wingAngle = 0.83*bird.flap
                group(0,-6,rotate:-wingAngle) {
                    shape(Line(1,2).q(-2,-31,-39,-38).q(-33,-3,1,2).close(),rgb(0x316392))
                }
                shape(Line(-22,3).l(-62,-3).l(-54,6).l(-61,12).q(-47,17,-18,12).close(),rgb(0x489ac8))
                oval(0,0,34,26,rgb(0x72cce8),3.4)
                oval(11,6,21,18,ginger)
                shape(Line(28,-11).l(48,-6).l(29,1).close(),honey,2.7)
                oval(17,-11,6,7,outline)
                oval(19,-14,2,2,white)
                group(-11,0,rotate:0.88*bird.flap+0.12) {
                    let wing = Line(5,4).q(-5,16,-32,4).l(-26,2)
                        .q(-40,0,-49,-16).l(-38,-14).q(-46,-20,-49,-30)
                        .q(7,-28,5,4).close()
                    shape(wing,rgb(0x3e8ac0))
                    stroke(Line(-33,-17).q(-18,-16,-7,-6),rgb(0xa3e9f6),4)
                }
            }
        }
    }
}
