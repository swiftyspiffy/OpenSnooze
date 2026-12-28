// From the project root on a Mac, regenerate the illustrations with
// swiftc -parse-as-library App/MachineArt.swift App/GuideIllustration.swift Guides/RenderExamples.swift -o /tmp/render-guides && /tmp/render-guides
import AppKit
import SwiftUI

@main
enum RenderExamples {
    @MainActor static func main() throws {
        let folder = URL(fileURLWithPath: "Guides/Images", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for sample in GuideExample.allCases {
            let picture = GuideIllustration(example: sample)
                .frame(width: 308)
                .background(Color(red: 0.89, green: 0.96, blue: 0.96), in: .rect(cornerRadius: 22))
                .environment(\.colorScheme, .light)
            let renderer = ImageRenderer(content: picture)
            renderer.scale = 3
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                fatalError("Could not render \(sample.rawValue)")
            }
            try png.write(to: folder.appendingPathComponent(sample.rawValue + ".png"))
        }
    }
}
