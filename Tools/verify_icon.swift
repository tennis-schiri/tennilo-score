// macOS-only build artifact check. Compare actual decoded pixels, not filenames.
import Foundation
import CoreGraphics
import ImageIO

struct Result: Codable {
    let file: String
    let width: Int
    let height: Int
    let meanError: Double
    let differingFraction: Double
    let matches: Bool
}
let side = 48
func pixels(_ path: String) throws -> (CGImage, [UInt8]) {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil),
          let cs = CGColorSpace(name: CGColorSpace.sRGB) else {
        throw NSError(domain: "IconDecode", code: 1, userInfo: [NSLocalizedDescriptionKey: path])
    }
    var data = [UInt8](repeating: 0, count: side * side * 4)
    let rendered = data.withUnsafeMutableBytes { raw -> Bool in
        guard let ctx = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                  bytesPerRow: side * 4, space: cs,
                                  bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        ctx.interpolationQuality = .high
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: side, height: side))
        return true
    }
    guard rendered else { throw NSError(domain: "IconRender", code: 2) }
    return (img, data)
}
do {
    let args = Array(CommandLine.arguments.dropFirst())
    guard args.count >= 2 else { throw NSError(domain: "IconArguments", code: 3) }
    let (master, reference) = try pixels(args[0])
    guard master.width == 1024, master.height == 1024 else { throw NSError(domain: "IconMasterSize", code: 4) }
    var results = [Result]()
    for path in args.dropFirst() {
        let (image, actual) = try pixels(path)
        var total = 0, large = 0
        for i in actual.indices where i % 4 != 3 {
            let delta = abs(Int(reference[i]) - Int(actual[i]))
            total += delta
            if delta > 30 { large += 1 }
        }
        let count = Double(side * side * 3)
        let mean = Double(total) / count, fraction = Double(large) / count
        let opaque = actual.indices.filter { $0 % 4 == 3 }.allSatisfy { actual[$0] >= 250 }
        let ok = opaque && image.width == image.height && image.width >= 40 && mean <= 8 && fraction <= 0.08
        results.append(Result(file: URL(fileURLWithPath: path).lastPathComponent, width: image.width, height: image.height, meanError: mean, differingFraction: fraction, matches: ok))
    }
    let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write(try encoder.encode(results))
    if results.contains(where: { !$0.matches }) { exit(1) }
} catch {
    FileHandle.standardError.write(Data("\(error)\n".utf8)); exit(1)
}
