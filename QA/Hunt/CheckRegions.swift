import Foundation

/// Compare the release motion index with direct UInt64 accumulation over individual source cells.
@main struct CheckRegions {
    static func main() {
        var seed: UInt64 = 20_261_226
        func draw(_ count: Int) -> Int {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((seed >> 25) % UInt64(count))
        }
        var count = 0
        var rollover = 0
        var accumulator = 0
        var empty = 0
        for (w, h) in [(1, 1), (1, 120), (120, 1), (3, 7), (17, 13), (64, 64), (86, 120), (120, 120)] {
            var peaks = [UInt16](repeating: 0, count: w * h)
            var expectedPeaks = peaks
            for pattern in 0..<40 {
                var values = [UInt16](repeating: 0, count: w * h)
                for i in values.indices {
                    let x = i % w
                    let y = i / w
                    switch pattern {
                    case 0: break
                    case 1: values[i] = 2223
                    case 2: values[i] = 65535
                    case 3: values[i] = (i % 2 == 0 ? 65534 : 2)
                    case 4: values[i] = UInt16(65535 / w + (x < 65535 % w ? 1 : 0))
                    case 5: values[i] = UInt16(65535 / w + (x <= 65535 % w && w > 1 ? 1 : 0))
                    case 6: if i == 0 || i == w * h - 1 { values[i] = 1 }
                    case 7: if x >= w / 4 && y >= h / 3 && x < w * 3 / 4 { values[i] = UInt16(draw(2224)) }
                    case 8: if i.isMultiple(of: 14) { values[i] = UInt16(1 + draw(9)) }
                    default:
                        if draw(31) < pattern - 8 { values[i] = UInt16(draw(2224)) }
                    }
                    expectedPeaks[i] = max(expectedPeaks[i], values[i])
                }
                let index = MotionGrid(values, columns: w, peaks: &peaks)
                precondition(peaks == expectedPeaks)
                if index == nil {
                    empty += 1
                    precondition(values.allSatisfy { $0 == 0 })
                }
                for n in 0..<480 {
                    let x0 = n == 0 ? 0 : draw(w)
                    let y0 = n == 0 ? 0 : draw(h)
                    let x1 = n == 0 ? w : x0 + 1 + draw(w - x0)
                    let y1 = n == 0 ? h : y0 + 1 + draw(h - y0)
                    var sum: UInt64 = 0
                    for row in y0..<y1 {
                        for col in x0..<x1 { sum += UInt64(values[row * w + col]) }
                    }
                    let got = index?.sum(x0: x0, y0: y0, x1: x1, y1: y1) ?? 0
                    precondition(got == Int(sum), "sum mismatch at \(pattern) \(n)")
                    if sum > 65535 { rollover += 1 }
                    accumulator &+= got
                    count += 1
                }
            }
        }
        print("PASS", count, "direct sums", rollover, "over UInt16.max", empty, "empty grids", accumulator, "checksum")
    }
}
