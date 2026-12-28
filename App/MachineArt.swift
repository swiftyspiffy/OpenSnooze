import SwiftUI

struct MachineArt: View {
    let model: String

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 120, size.height / 78)
            context.translateBy(x: (size.width - scale * 120) / 2, y: (size.height - scale * 78) / 2)
            context.scaleBy(x: scale, y: scale)
            func finishColor(_ rgb: Int) -> Color {
                Color(red: Double(rgb >> 16) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255)
            }
            let shell = [Color.white, Color(red: 0.8, green: 0.86, blue: 0.92), Color.gray]
            let panel = [Color(red: 0.22, green: 0.3, blue: 0.38), .black]
            let light = Color(red: 0.22, green: 0.94, blue: 0.77)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ colors: [Color]) {
                let shape = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
                context.fill(shape, with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: x, y: y),
                                                         endPoint: CGPoint(x: x + w * 0.24, y: y + h)))
                context.stroke(shape, with: .color(.black.opacity(0.22)), lineWidth: 0.7)
            }
            func button(_ x: CGFloat, _ y: CGFloat) {
                box(x, y, 16, 10, 5, panel)
                box(x+6, y+3, 4, 4, 2, [light, .teal])
            }
            box(15, 67, 91, 6, 3, [.black.opacity(0.15), .clear])
            switch model {
            case "prisma":
                // Inclined charcoal face, silver divider and left hose outlet.
                let rim = finishColor(0x94A6BA)
                let graphite = finishColor(0x343D49)
                var side = Path()
                side.move(to: CGPoint(x: 84, y: 9))
                side.addQuadCurve(to: CGPoint(x: 103, y: 21), control: CGPoint(x: 99, y: 8))
                side.addLine(to: CGPoint(x: 115, y: 57))
                side.addQuadCurve(to: CGPoint(x: 107, y: 67), control: CGPoint(x: 119, y: 67))
                side.addLine(to: CGPoint(x: 76, y: 67))
                side.closeSubpath()
                context.fill(side, with: .linearGradient(Gradient(colors: [rim, graphite, .black]),
                                                          startPoint: CGPoint(x: 91, y: 10), endPoint: CGPoint(x: 113, y: 65)))
                context.stroke(side, with: .color(.black.opacity(0.22)), lineWidth: 0.7)

                let upright = context
                context.concatenate(CGAffineTransform(a: 1, b: 0, c: -0.18, d: 1, tx: 12, ty: 0))
                box(8, 9, 84, 58, 10, [rim, graphite, .black])
                box(9, 17, 82, 49, 8, [.init(white: 0.26), .black])
                box(29, 10, 2, 56, 1, shell)
                box(37, 22, 47, 22, 4, [.black, finishColor(0x112535)])
                for x: CGFloat in [47, 53, 65, 71] {
                    box(x, 28, 3, 9, 1.5, [.white, .cyan])
                }
                for y: CGFloat in [30, 34] { box(59.5, y, 2, 2, 1, [.white, .cyan]) }
                for x: CGFloat in [37, 45, 69, 77] { box(x, 48, 7, 4, 2, [rim, graphite]) }
                box(54, 46, 13, 13, 6.5, shell)
                box(56, 48, 9, 9, 4.5, panel)
                box(59, 51, 3, 3, 1.5, [light, .teal])
                context = upright
                box(5, 32, 22, 15, 7.5, [rim, .black, graphite])
                box(4, 31, 15, 17, 7.5, shell)
                box(6, 33, 11, 13, 5.5, panel)
            case "luna_travelpap":
                // Brushed metal sleeve between rounded dark end caps. The blue
                // Bluetooth button is on the left of the recessed top strip.
                let chrome = finishColor(0x94A6BA)
                let edge = finishColor(0x34394C)
                box(29, 58, 60, 9, 4, [.gray, .white, chrome])
                box(4, 13, 112, 49, 24, [chrome, edge, .black, .black, edge, .black])
                var sleeve = Path()
                sleeve.move(to: CGPoint(x: 34, y: 13))
                sleeve.addLine(to: CGPoint(x: 89, y: 13))
                sleeve.addCurve(to: CGPoint(x: 84, y: 62), control1: CGPoint(x: 79, y: 20), control2: CGPoint(x: 77, y: 53))
                sleeve.addLine(to: CGPoint(x: 29, y: 62))
                sleeve.addCurve(to: CGPoint(x: 34, y: 13), control1: CGPoint(x: 20, y: 54), control2: CGPoint(x: 22, y: 21))
                context.fill(sleeve, with: .linearGradient(Gradient(colors: [chrome, .white, .white, chrome, .white, chrome]),
                                                           startPoint: CGPoint(x: 56, y: 13), endPoint: CGPoint(x: 52, y: 62)))
                context.stroke(sleeve, with: .color(.white.opacity(0.52)), lineWidth: 0.7)
                box(39, 14, 39, 9, 5, [.white, chrome])
                box(41, 15, 35, 6.5, 3, [edge, .gray])
                box(42, 15, 10, 6.5, 3, [.cyan, .blue])
                box(69, 16.5, 4, 4, 2, [.white, chrome])
                for (inset, color) in [(CGFloat(0), chrome), (1, Color.black), (3, chrome), (4, Color.black)] {
                    let rim = CGRect(x: 98, y: 22, width: 17, height: 32).insetBy(dx: inset, dy: inset * 1.6)
                    context.fill(Path(ellipseIn: rim), with: .color(color))
                }
                box(11, 42, 12, 3, 1.5, [.black, edge])
                context.draw(Text(verbatim: "LUNA").font(.system(size: 5, weight: .bold, design: .rounded))
                    .foregroundColor(edge), at: CGPoint(x: 53, y: 41))
            case "luna_g3x", "luna_g3_bpap":
                // Inclined glass face, chrome dial and clear, split-level reservoir.
                let bilevel = model == "luna_g3_bpap"
                let chrome = finishColor(0x94A6BA)
                let ice = finishColor(0xA0DEF9)
                box(10, 61, 99, 6, 3, [chrome, bilevel ? .gray : .black])
                box(4, 12, 112, 52, 8, bilevel ? shell : [chrome, .init(white: 0.2), .black])
                box(60, 13, 55, 49, 7, [.white, .init(white: 0.79), chrome])
                box(65, 15, 47, 13, 3, [.white, ice.opacity(0.36), chrome])
                box(65, 30, 49, 29, 4, [ice, .white, chrome])
                box(70, 36, 42, 17, 2, [.white.opacity(0.8), .cyan.opacity(0.32)])
                box(102, 33, 8, 1.3, 0.6, [.teal, .mint])
                var face = Path()
                face.move(to: CGPoint(x: 12, y: 13))
                face.addLine(to: CGPoint(x: 63, y: 13))
                face.addLine(to: CGPoint(x: 72, y: 63))
                face.addLine(to: CGPoint(x: 12, y: 63))
                face.addQuadCurve(to: CGPoint(x: 5, y: 56), control: CGPoint(x: 5, y: 63))
                face.addLine(to: CGPoint(x: 8, y: 19))
                face.addQuadCurve(to: CGPoint(x: 12, y: 13), control: CGPoint(x: 8, y: 13))
                let finish: [Color] = bilevel ? [.white, finishColor(0xDFE5EC)] : [.init(white: 0.22), .black]
                context.fill(face, with: .linearGradient(Gradient(colors: finish),
                    startPoint: .zero, endPoint: CGPoint(x: 54, y: 34)))
                box(49, 23, 15, 15, 7.5, [.white, chrome, .white])
                if bilevel {
                    // White fascia, blue-ringed dial, backlit menu and dedicated Home key.
                    let blue = finishColor(0x087ABE)
                    context.stroke(face, with: .color(chrome.opacity(0.6)), lineWidth: 0.7)
                    box(13, 19, 32, 22, 1, [ice, .white, ice])
                    box(13, 19, 32, 3, 0.5, [blue, .indigo])
                    box(14, 23, 6, 11, 0.5, [ice, .cyan])
                    for x in [CGFloat(22), 28, 34, 40] {
                        box(x, 26, 3, 3, 1, [ice, blue])
                        box(x, 31, 3, 0.7, 0.3, [ice, blue])
                    }
                    box(50, 24, 13, 13, 6.5, [blue, .cyan, blue])
                    box(51.5, 25.5, 10, 10, 5, [.white, .init(white: 0.86)])
                    box(33, 45, 12, 8, 1.5, [.white, .init(white: 0.9)])
                    var home = Path()
                    home.addLines([CGPoint(x: 36, y: 49), CGPoint(x: 39, y: 46.8), CGPoint(x: 42, y: 49)])
                    context.stroke(home, with: .color(blue), lineWidth: 0.8)
                    box(37.5, 49, 3, 2, 0.3, [ice, blue])
                } else {
                    box(13, 19, 32, 23, 2, [.init(white: 0.23), finishColor(0x112535)])
                    for x in [CGFloat(21), 26, 32, 37] {
                        box(x, 25, 2.7, 7, 1, [ice, .cyan])
                    }
                    box(21, 36, 18, 1.3, 0.6, [.cyan, ice])
                    box(50.5, 24.5, 12, 12, 6, [.init(white: 0.25), .black])
                    box(33, 48, 12, 8, 2, [.init(white: 0.24), .black])
                    box(37, 51, 4, 2, 1, [chrome, .gray])
                }
            case "airsense_10":
                // Dark sloping face, square screen, silver control dial and clear water tub.
                let rim = Color(red: 0.44, green: 0.52, blue: 0.62)
                box(67, 19, 50, 48, 11, [rim, .init(white: 0.26), .black])
                box(77, 24, 38, 38, 7, [.white.opacity(0.84), .cyan.opacity(0.26), rim])
                box(79, 47, 34, 11, 3, [.cyan.opacity(0.38), .init(white: 0.78)])
                box(4, 10, 80, 58, 11, [rim, .init(white: 0.16), .black])
                box(4, 16, 78, 48, 9, [.init(white: 0.27), .black])
                box(15, 21, 32, 35, 3, [.black, rim])
                box(17, 23, 28, 31, 2, [.init(white: 0.04), .init(white: 0.13)])
                box(19, 26, 24, 6, 1, [.cyan, .blue])
                for i in 0..<3 { box(20, 35 + CGFloat(i)*5, 17, 2, 1, [.white, rim]) }
                box(53, 27, 24, 24, 12, shell)
                box(56, 30, 18, 18, 9, [rim, .black, .init(white: 0.18)])
                box(27, 58, 8, 3, 1.5, [.white, rim])
                button(28, 5)
            case "transcend_micro":
                box(72, 26, 30, 28, 8, panel)
                box(16, 7, 74, 62, 31, shell)
                box(18, 4, 70, 57, 29, [.white, .init(white: 0.87)])
                box(24, 10, 58, 45, 22, [.init(white: 0.91), .white])
                button(45, 17)
                for i in 0..<3 { box(39 + CGFloat(i)*11, 35, 6, 5, 2, [.gray, .black]) }
            case "dreamstation_2":
                // Smoked humidifier at the rear, inset gloss lid and hose outlet.
                let rim = Color(red: 0.45, green: 0.49, blue: 0.52)
                let graphite = Color(red: 0.18, green: 0.21, blue: 0.24)
                box(16, 44, 82, 26, 13, [graphite, .black])
                box(5, 13, 102, 54, 23, [rim, graphite, .black])
                box(5, 8, 102, 44, 22, [.init(white: 0.65), graphite, rim])
                box(10, 10, 92, 37, 18, [graphite, .black, .init(white: 0.11)])
                box(14, 24, 6, 9, 3, [.black, graphite])
                var seam = Path()
                seam.move(to: CGPoint(x: 41, y: 8))
                seam.addLine(to: CGPoint(x: 41, y: 66))
                context.stroke(seam, with: .color(.black.opacity(0.85)), lineWidth: 1)
                box(54, 17, 22, 24, 2, [.black, Color(red: 0.03, green: 0.10, blue: 0.15)])
                for row in 0..<3 {
                    let y = CGFloat(21 + row * 5)
                    box(57, y, 8, 1.5, 0.7, [.white, rim])
                    box(68, y, 5, 1.5, 0.7, [.cyan, .teal])
                }
                box(57, 36, 16, 2, 1, [.teal, .cyan])
                box(81, 22, 13, 12, 6, [.white, rim, .white])
                box(82.5, 23.5, 10, 9, 4.5, [graphite, .black])
                box(97, 40, 12, 21, 6, [.black, graphite])
                box(101, 43, 14, 15, 4, [rim, .black, graphite])
                box(110, 43, 8, 15, 4, [.white, rim])
                box(111, 45, 6, 11, 3, [.black, graphite])
            case "airmini":
                box(3, 32, 24, 26, 7, panel)
                box(18, 16, 96, 50, 24, shell)
                box(23, 27, 87, 36, 18, panel)
                box(39, 41, 6, 6, 3, [light, .teal])
                for i in 0..<6 { box(55+CGFloat(i)*6, 36, 3, 19, 1.5, [.gray, .init(white: 0.3)]) }
                button(55, 14)
            case "hms_cpap":
                for i in 0...2 {
                    let y = CGFloat(8+i*21)
                    box(15, y, 90, 18, 6, panel)
                    box(23, y+6, 6, 6, 3, [light, .teal])
                    box(40, y+6, 51, 5, 2, shell)
                }
            default:
                box(3, 11, 114, 57, 15, shell)
                box(87, 17, 30, 45, 9, [.white.opacity(0.5), .cyan.opacity(0.18)])
                box(7, 15, 80, 44, 12, panel)
                box(17, 21, 47, 33, 5, [.black, .init(white: 0.2)])
                box(21, 25, 18, 19, 2, [.cyan, .blue])
                box(41, 25, 19, 19, 2, [.purple, .indigo])
                box(21, 46, 39, 4, 2, [.teal, .blue])
                button(40, 6)
            }
        }.aspectRatio(120/78, contentMode: .fit).accessibilityHidden(true)
    }
}
