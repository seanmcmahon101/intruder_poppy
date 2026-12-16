import CoreGraphics

struct Expression {
    var open: CGFloat = 1
    var lookX: CGFloat = 0
    var lookY: CGFloat = 0
    var tongue: CGFloat = 0
    var yawn: CGFloat = 0
    var flick: CGFloat = 0
    var alert: CGFloat = 0
}

extension Canvas {
    func face(_ f: Expression) {
        // The blaze stays on Poppy's left even when she turns around.
        for s: CGFloat in [-1,1] {
            let flick = s < 0 ? max(f.flick,0) : max(-f.flick,0)
            group(s * 72, -41, rotate: s * (flick * 0.46 - f.alert * 0.08), sx:s) {
                let ear = Line(-34,-3).q(-20,-34,25,-62).q(32,-67,33,-58)
                    .c(41,-21,35,8,16,25).close()
                shape(ear, dark)
                clip(ear) {
                    fill(Line(-8,3).q(-2,-32,28,-58).q(40,-5,16,18).close(), s < 0 ? ginger : rgb(0xa97668))
                    fill(Line(0,-4).q(3,-28,28,-53).q(34,-14,20,11).close(),rgb(0xe39789))
                    fill(Line(22,-41).q(9,-23,8,-7).l(19,1).q(27,-16,22,-41),rgb(0xffc3a1))
                    fill(Line(36,-12).l(22,-3).l(26,-12).l(13,-3).l(13,14).l(34,12), s < 0 ? honey : coal)
                }
            }
        }
        let head = Line(0,-81).c(53,-81,108,-25,109,17)
            .c(110,49,58,78,0,78).c(-58,78,-110,49,-109,17)
            .c(-108,-25,-53,-81,0,-81).close()
        clip(head) {
            gradient(pt(0,-75),pt(0,68), [dark,rgb(0x413d40),coal])
            // Mottled cheek, warm half-mask and the small white patch under her nose.
            fill(Line(-120,-12).q(-94,-14,-82,-30).l(-84,-20).q(-68,-25,-64,-36)
                 .q(-64,-18,-80,-12).l(-72,-12).q(-89,2,-89,12)
                 .q(-83,33,-53,44).l(-62,45).q(-46,56,-32,55).l(-31,87).l(-120,73),ginger)
            fill(Line(-111,6).q(-90,11,-82,23).l(-97,18).q(-91,31,-62,41)
                 .q(-70,44,-80,41).l(-60,67).l(-110,59),honey)
            fill(Line(-6,39).q(14,20,22,1).q(32,-19,54,-17).l(48,-11)
                 .q(74,-22,81,-12).q(87,-5,114,-9).l(119,77).l(5,86).l(-8,62),ginger)
            fill(Line(0,24).q(18,22,37,25).l(28,29).q(55,33,92,13)
                 .l(85,21).q(104,17,114,6).l(108,70).l(9,86).l(-6,59),honey)
            fill(Line(86,-6).l(115,2).l(112,11).q(92,11,78,17).q(93,4,86,-6),rust)
            fill(Line(-3,-77).q(7,-69,5,-57).l(13,-64).q(12,-45,1,-39)
                 .l(2,-45).l(-7,-39).q(-2,-60,-11,-75),ginger)
            fill(Line(-65,-63).q(-65,-44,-42,-40).l(-46,-47).l(-34,-44)
                 .q(-44,-58,-36,-75),ginger)
            fill(Line(42,-41).q(61,-42,70,-63).l(53,-72).q(55,-60,42,-41),rust)
            fill(Line(-27,-34).q(-12,-26,-6,-8).l(0,-16).q(13,-12,17,9)
                 .l(26,6).l(14,41).l(-7,37).q(-16,26,-9,11).l(-15,14)
                 .q(-9,-10,-27,-34),honey)
            fill(Line(-2,15).q(9,16,12,34).q(33,45,37,72).l(9,87)
                 .l(-50,78).q(-39,67,-43,53).q(-37,55,-34,58)
                 .q(-40,34,-15,34).q(-1,34,-2,15),cream)
            fill(Line(0,32).c(9,21,24,28,33,35).q(12,51,27,64).q(9,65,0,53),honey)
            fill(Line(-109,23).c(-64,84,69,81,109,23).l(109,90).l(-109,90),shade)
            fill(Line(-85,-20).q(-17,-99,83,-23).q(8,-114,-65,-57),rgb(0xffffff,0.045))
        }
        stroke(head,outline,3.8)
        group(f.lookX * 7, f.lookY * 3) {
            for s: CGFloat in [-1,1] {
                group(50*s, 13) { eye(f) }
                for i in 0..<3 {
                    let n = CGFloat(i)
                    group(0,0,sx:s) {
                        let base = 29+n*8
                        let w = Line(79,base).q(112,base-10+9*n,140-6*n,base-6+n*13)
                        stroke(w,rgb(0xfff7df,0.48),4)
                        stroke(w,outline,2.2)
                    }
                }
            }
            group(0,36) {
                if f.yawn > 0 {
                    group(0,5,sx:0.75+0.25*f.yawn,sy:f.yawn) {
                        oval(0,12,14,16,outline)
                        oval(0,19,9,7,blush)
                    }
                }
                if f.tongue > 0 {
                    group(0,9,rotate:0.16,sy:f.tongue) {
                        shape(Line(-10,-2).l(11,-2).c(14,27,-12,27,-10,-2).close(),blush,2.6)
                        stroke(Line(1,2).q(0,6,1,9),rgb(0xc65469),2)
                    }
                }
                stroke(Line(-19,8).c(-14,15,-3,13,0,3).c(3,13,14,15,19,8),outline,3.6)
                shape(Line(-7,-4).q(0,-7,7,-4).q(10,-2,1,4).q(0,5,-1,4).q(-10,-2,-7,-4).close(),blush,2.8)
            }
        }
    }

    private func eye(_ f: Expression) {
        let o = f.open
        if o < 0.14 {
            stroke(Line(-22,-2).q(0,15,22,-2),outline,5.5)
            return
        }
        let lid = Line(-27,0).c(-27,-36*o,27,-36*o,27,0)
            .c(27,36*o,-27,36*o,-27,0).close()
        clip(lid) {
            gradient(pt(0,-24),pt(0,24),[rgb(0x9cb670),rgb(0xd5ec9a),rgb(0xf0f4ab)])
            let r = 19.6 + 2.7 * f.alert
            group(f.lookX*5, f.lookY*4) {
                oval(0,1,r,r+1,rgb(0x100f15))
                fill(Line(-15,10).q(1,16,15,9).q(2,25,-15,10),rgb(0x2f2933))
                group(11,-10,rotate:-0.59) { oval(0,0,4.1,6.3,white) }
                oval(15,-2,1.7,1.7,white)
            }
        }
        stroke(lid,outline,4)
    }
}
