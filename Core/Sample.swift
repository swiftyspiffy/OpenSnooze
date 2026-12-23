import Foundation

extension Archive {
    static func example(now: Date = .now) -> Archive {
        let today = Day(local: now)
        let zone = TimeZone.current
        var cal = Day.calendar
        cal.timeZone = zone
        var nights: [Night] = []
        for offset in (1...100).reversed() where offset != 15 && offset != 37 {
            let day = today.advanced(-offset)
            if offset == 22 {
                nights.append(Night(day: day, minutes: 0, score: 0, scoreName: AirSenseScore.label))
                continue
            }
            let minutes = offset == 1 ? 452 : 272 + (offset * 83) % 226
            let leak95 = Double(63+offset*21%135)/10
            var parts = Day.calendar.dateComponents([.year,.month,.day], from: day.value)
            parts.hour = 22
            parts.minute = 34
            guard let start = cal.date(from: parts) else { continue }
            let pause = minutes * 30
            let gap = offset % 5 == 0 ? 0 : 540
            func at(_ seconds: Int) -> Date { start.addingTimeInterval(Double(seconds)) }
            var moments = [Moment(kind: .therapyStart, time: start), Moment(kind: .maskOn, time: at(1))]
            if gap > 0 {
                moments.append(Moment(kind: .maskOff, time: at(pause)))
                moments.append(Moment(kind: .maskOn, time: at(pause+gap)))
            }
            let count = 11 + offset % 9
            for i in 1...count {
                let s = minutes * 60 * i / (count+1)
                let kind: Moment.Kind = i % 4 == 0 ? .centralApnea : (i % 3 == 0 ? .hypopnea : .obstructiveApnea)
                moments.append(Moment(kind: kind, time: at(s + (s >= pause ? gap : 0)), seconds: 11 + i % 8))
            }
            moments.append(Moment(kind: .therapyStop, time: at(minutes*60+gap)))
            let ahi = Double(count*60)/Double(minutes)
            var traces = [Trace(name:"Therapy pressure",unit:"cmH₂O",points:[]),
                          Trace(name:"Leak",unit:"L/min",points:[]),
                          Trace(name:"Respiratory rate",unit:"/min",points:[])]
            for i in 0..<minutes {
                let t = Double(i + offset*3)
                let time = at(i * 60 + (i * 60 >= pause ? gap : 0))
                let pressure = 7.4 + sin(t/21) + 0.5*sin(t/9) + 0.12*cos(t)
                let leak = 2.0 + pow(1.0 + sin(t/17),3) * (1.0 + 0.4*cos(t/3))
                traces[0].points.append(.init(time:time,value:pressure))
                traces[1].points.append(.init(time:time,value:leak))
                traces[2].points.append(.init(time:time,value:14 + cos(t/20) + sin(t/3)))
            }
            let pairs = gap > 0 ? 2 : 1
            guard let points = AirSenseScore(minutes: minutes, leak: leak95, ahi: ahi, pairs: pairs) else { continue }
            nights.append(Night(day: day, minutes: minutes, score: points.total, usagePoints: points.usage,
                                sealPoints: points.seal, eventPoints: points.events, maskPoints: points.mask, ahi: ahi,
                                leak: leak95, pairs: pairs,
                                timeline: moments.sorted { $0.time < $1.time }, traces:traces, scoreName: AirSenseScore.label))
        }
        return Archive(source: "Sample data", created: now, zone: zone.identifier, nights: nights,
                       device: "AirSense 11 AutoSet", mask: "Nasal mask",
                       supplies: [
                        Supply(category: "Machine", name: "Air filter", due: today.advanced(7), interval: 30),
                        Supply(category: "Machine", name: "Water tub", due: today.advanced(88), interval: 180),
                        Supply(category: "Mask", name: "Cushion", due: today.advanced(-2), interval: 30),
                        Supply(category: "Mask", name: "Headgear", due: today.advanced(49), interval: 180)],
                       awards: [Award(milestone: .nights(30), date: today.advanced(-68)),
                                Award(milestone: .nights(7), date: today.advanced(-93))],
                       streak: 14, best: 39, isSample: true)
    }
}
