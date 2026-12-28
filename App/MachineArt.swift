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
            if model == "prisma" {
                drawPrisma(in: &context)
                return
            }
            box(15, 67, 91, 6, 3, [.black.opacity(0.15), .clear])
            switch model {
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

    private func drawPrisma(in canvas: inout GraphicsContext) {
        canvas.translateBy(x: 11, y: -2)
        canvas.scaleBy(x: 0.15, y: 0.15)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func line(_ vertices: CGPoint...) -> Path { Path { $0.addLines(vertices) } }
        func gradient(_ tones: [Double], _ start: CGPoint, _ end: CGPoint) -> GraphicsContext.Shading {
            .linearGradient(Gradient(colors: tones.map { Color(white: $0) }), startPoint: start, endPoint: end)
        }
        let silver = Color(white: 0.92)
        let edge = Color(white: 0.46)

        // The rolled top continues down into the triangular right side.
        var body = line(point(20, 423), point(155, 71), point(534, 76))
        body.addQuadCurve(to: point(587, 127), control: point(574, 73))
        body.addLine(to: point(635, 327))
        body.addQuadCurve(to: point(613, 384), control: point(643, 367))
        body.addLine(to: point(416, 506))
        body.addQuadCurve(to: point(400, 508), control: point(410, 511))
        body.closeSubpath()
        canvas.fill(body, with: gradient([0.09, 0.28, 0.18], point(423, 255), point(623, 310)))
        canvas.stroke(body, with: .color(edge), lineWidth: 3)
        canvas.stroke(line(point(574, 106), point(565, 408)), with: .color(.black.opacity(0.65)), lineWidth: 2)
        var side = canvas
        side.concatenate(CGAffineTransform(a: 1, b: 0.5, c: -0.27, d: 1, tx: 526, ty: 118))
        for (y, height) in [(CGFloat(0), CGFloat(86)), (90, 89), (186, 118)] {
            let cover = Path(roundedRect: CGRect(x: 0, y: y, width: 25, height: height), cornerRadius: 5)
            side.fill(cover, with: gradient([0.08, 0.27, 0.19], .zero, point(25, 0)))
            side.stroke(cover, with: .color(.black.opacity(0.8)), lineWidth: 2)
        }
        side.stroke(line(point(11, 205), point(11, 276)), with: .color(.black), lineWidth: 4)

        var front = line(point(404, 508), point(29, 430))
        front.addQuadCurve(to: point(19, 401), control: point(12, 428))
        front.addLine(to: point(105, 111))
        front.addQuadCurve(to: point(181, 36), control: point(130, 31))
        front.addLine(to: point(539, 76))
        front.addQuadCurve(to: point(568, 92), control: point(559, 76))
        front.addQuadCurve(to: point(490, 160), control: point(517, 69))
        front.addLine(to: point(406, 478))
        front.closeSubpath()
        canvas.fill(front, with: gradient([0.45, 0.12, 0.22, 0.115], point(32, 192), point(483, 317)))
        canvas.stroke(front, with: .color(.black.opacity(0.65)), lineWidth: 3)
        var top = canvas
        top.clip(to: front)
        top.fill(Path(CGRect(x: 0, y: 0, width: 600, height: 106)),
                 with: gradient([0.6, 0.24, 0.09], point(175, 33), point(169, 94)))
        top.fill(line(point(105, 111), point(501, 161), point(571, 60), point(134, 12)),
                 with: gradient([0.58, 0.26, 0.105, 0.17], point(178, 35), point(169, 120)))
        top.stroke(line(point(156, 47), point(215, 54)), with: .color(.black), lineWidth: 4)
        canvas.stroke(line(point(105, 111), point(490, 161)), with: .color(.black), lineWidth: 3)
        canvas.stroke(line(point(47, 305), point(432, 376)), with: .color(.black), lineWidth: 3)
        var trim = Path()
        trim.move(to: point(90, 441))
        trim.addQuadCurve(to: point(89, 417), control: point(84, 434))
        trim.addLine(to: point(176, 120))
        trim.addQuadCurve(to: point(229, 42), control: point(193, 54))
        canvas.stroke(trim, with: .color(silver), lineWidth: 5)

        // Recessed display, seven-segment clock and the four membrane keys.
        var face = canvas
        face.concatenate(CGAffineTransform(a: 1, b: 0.14, c: -0.28, d: 1, tx: 196, ty: 149))
        face.fill(Path(CGRect(x: 0, y: 0, width: 257, height: 128)),
                  with: gradient([0.13, 0.055, 0.095], .zero, point(245, 113)))
        face.draw(Text(verbatim: "LÖWENSTEIN").font(.system(size: 9, weight: .semibold))
            .foregroundColor(silver), at: point(-65, 4))
        let segments = [line(point(2, 0), point(19, 0)), line(point(21, 3), point(21, 20)),
                        line(point(2, 23), point(19, 23)), line(point(0, 26), point(0, 43)),
                        line(point(2, 46), point(19, 46)), line(point(21, 26), point(21, 43)),
                        line(point(0, 3), point(0, 20))]
        for (x, active) in [(CGFloat(73), [0,1,2,3,4]), (102, [0,1,2,3,4]),
                            (134, [0,1,2,4,5]), (163, [0,1,3,4,5,6])] {
            var digit = face
            digit.translateBy(x: x, y: 52)
            for i in active { digit.stroke(segments[i], with: .color(Color(white: 0.75)), lineWidth: 5) }
        }
        for y: CGFloat in [70, 89] {
            face.fill(Path(ellipseIn: CGRect(x: 126, y: y, width: 4, height: 5)), with: .color(silver))
        }
        for x: CGFloat in [-5, 44, 155, 206] {
            let key = Path(roundedRect: CGRect(x: x, y: 135, width: 42, height: 31), cornerRadius: 3)
            face.fill(key, with: .color(.black.opacity(0.45)))
            face.stroke(key, with: .color(silver), lineWidth: 2)
        }
        for x: CGFloat in [16, 65] {
            face.stroke(line(point(x-7, 151), point(x+7, 151)), with: .color(silver), lineWidth: 3)
        }
        face.stroke(line(point(65, 144), point(65, 158)), with: .color(silver), lineWidth: 3)
        for y: CGFloat in [145, 151, 157] {
            face.stroke(line(point(167, y), point(185, y)), with: .color(silver), lineWidth: 2.5)
        }
        face.fill(line(point(217, 154), point(235, 145), point(235, 154)), with: .color(silver))
        face.fill(line(point(115, 143), point(121, 133), point(128, 143)), with: .color(silver))
        for (radius, color) in [(CGFloat(37), Color.black), (35, silver), (23, Color(white: 0.1))] {
            let rim = CGRect(x: 122-radius, y: 180-radius, width: 2*radius, height: 2*radius)
            face.fill(Path(ellipseIn: rim), with: .color(color))
        }
        var power = Path()
        power.addArc(center: point(122, 180), radius: 10, startAngle: .degrees(-60), endAngle: .degrees(240), clockwise: false)
        face.stroke(power, with: .color(silver), lineWidth: 2.5)
        face.stroke(line(point(122, 167), point(122, 179)), with: .color(silver), lineWidth: 3)

        // Glossy left outlet projects toward the viewer.
        canvas.fill(Path(ellipseIn: CGRect(x: 84, y: 187, width: 51, height: 86)), with: .color(.black))
        var tube = line(point(43, 211), point(102, 190))
        tube.addCurve(to: point(113, 248), control1: point(133, 182), control2: point(144, 236))
        tube.addLine(to: point(59, 269))
        canvas.fill(tube, with: gradient([0.12, 0.68, 0.09, 0.025, 0.33, 0.03], point(76, 199), point(96, 257)))
        canvas.stroke(tube, with: .color(edge), lineWidth: 2)
        let socket = CGRect(x: 29, y: 211, width: 49, height: 59)
        canvas.fill(Path(ellipseIn: socket), with: .color(.black))
        canvas.stroke(Path(ellipseIn: socket), with: .color(edge), lineWidth: 4)
    }
}
