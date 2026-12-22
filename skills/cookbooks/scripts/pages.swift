// Turns a video, photos or PDFs of a cookbook into page pictures and their text, with what macOS ships.
//   swift -O pages.swift gather WORK FILE... [--numbers top]     stills in WORK, and sheets of their page numbers
//   swift -O pages.swift file WORK BOOK [--middle 0.47]          pages into BOOK/pages, by WORK/numbers.txt, cut at the fold
import AVFoundation
import AppKit
import PDFKit
import Vision

struct Outline { let w: Int, h: Int, p: [Float] }
/// One moment of a video: where each word is, how many letters each page shows, and how it looks when there are few words.
struct Still { let time: CMTime, outline: Outline, sharp: Double, words: [String: [CGPoint]], count: Int, left: Int, right: Int }

func fail(_ why: String) -> Never { FileHandle.standardError.write(Data((why + "\n").utf8)); exit(1) }

func save(_ image: CGImage, _ url: URL) {
  let to = CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil)
  if let to { CGImageDestinationAddImage(to, image, [kCGImageDestinationLossyCompressionQuality: 0.88] as CFDictionary) }
  guard let to, CGImageDestinationFinalize(to) else { fail("could not write \(url.path)") }
}

func load(_ url: URL) -> CGImage {
  let full = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
              kCGImageSourceThumbnailMaxPixelSize: 8000] as CFDictionary
  guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateThumbnailAtIndex(source, 0, full) else { fail("cannot read \(url.path)") }
  return image
}

func canvas(_ w: Int, _ h: Int, gray: Bool = false) -> CGContext {
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                    space: gray ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: gray ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.noneSkipLast.rawValue)!
  c.interpolationQuality = .high; c.setFillColor(gray: 1, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
  return c
}

func label(_ s: String, _ c: CGContext, _ x: Int, _ y: Int, _ size: CGFloat) {
  NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
  NSString(string: s).draw(at: CGPoint(x: x, y: y), withAttributes: [.font: NSFont.boldSystemFont(ofSize: size), .foregroundColor: NSColor.red])
}

func text(_ image: CGImage) async throws -> String {
  try await RecognizeDocumentsRequest().perform(on: image).map { $0.document.text.transcript }.joined(separator: "\n")
}

/// Letters that small print makes hard to tell apart count as one, so a word misread one time in two still matches itself.
let twins = Dictionary(uniqueKeysWithValues: zip("puhbgljt1cov0r5", "nnnndiiiieeyens"))

func still(_ image: CGImage, _ time: CMTime) async throws -> Still {
  var look = RecognizeTextRequest(); look.recognitionLevel = .accurate; look.usesLanguageCorrection = false
  let middle = image.width > image.height ? fold(image) : 1
  var words: [String: [CGPoint]] = [:], count = 0, left = 0, right = 0
  for line in try await look.perform(on: image) {
    guard let read = line.topCandidates(1).first, read.confidence >= 0.3 else { continue }
    let box = line.boundingBox.cgRect, all = Array(read.string.lowercased())
    if box.midX < middle { left += all.count } else { right += all.count }
    var at = 0
    for word in all.split(omittingEmptySubsequences: false, whereSeparator: { !$0.isLetter && !$0.isNumber }) {
      if word.count > 1 {
        let x = box.minX + box.width * (Double(at) + Double(word.count) / 2) / Double(all.count)
        words[String(word.map { twins[$0] ?? $0 }), default: []].append(CGPoint(x: x, y: box.midY)); count += 1
      }
      at += word.count + 1
    }
  }
  return Still(time: time, outline: outline(image), sharp: sharpness(image), words: words, count: count, left: left, right: right)
}

/// Whether two moments show the same spread: the same words in the same places, allowing for a phone that moves. Recipes in one book
/// repeat each other's phrases, so the words alone are not enough. With few words on either, the pictures decide.
func same(_ one: Still, _ two: Still) -> Bool {
  let (a, b) = one.count <= two.count ? (one, two) : (two, one), few = 12
  if b.count < few || a.count < few { return b.count < 5 * few && alike(one.outline, two.outline) >= 0.5 }
  let moves = a.words.compactMap { word, at -> CGPoint? in
    guard at.count == 1, let to = b.words[word], to.count == 1 else { return nil }
    return CGPoint(x: to[0].x - at[0].x, y: to[0].y - at[0].y)
  }
  if moves.count < 4 { return false }
  let dx = moves.map(\.x).sorted()[moves.count / 2], dy = moves.map(\.y).sorted()[moves.count / 2]
  let found = a.words.reduce(0) { sum, word in
    let to = b.words[word.key] ?? []
    return sum + word.value.count { p in to.contains { abs($0.x - p.x - dx) < 0.03 && abs($0.y - p.y - dy) < 0.03 } }
  }
  // Faint print is read differently each time, so half the words will do when the pictures hardly differ.
  let share = Double(found) / Double(a.count)
  return share >= 0.8 || share >= 0.5 && alike(one.outline, two.outline) >= 0.9
}

/// How crisp the print is: the summed step between neighbouring pixels at a fixed width.
func sharpness(_ image: CGImage) -> Double {
  let w = 1600, h = max(2, image.height * w / image.width), p = gray(image, w, h)
  var sum: Float = 0
  for y in stride(from: 0, to: h, by: 2) { for x in 1..<w { let d = p[y*w+x] - p[y*w+x-1]; sum += d*d } }
  return Double(sum)
}

func gray(_ image: CGImage, _ w: Int, _ h: Int) -> [Float] {
  let c = canvas(w, h, gray: true); c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
  let p = c.data!.assumingMemoryBound(to: UInt8.self), row = c.bytesPerRow
  return (0..<h).flatMap { y in (0..<w).map { Float(p[y*row+$0]) } }
}

/// A small copy with the light taken out, so shadow and glare do not count as change.
func outline(_ image: CGImage) -> Outline {
  let w = 200, h = image.height * w / image.width, c = canvas(w/5, max(2, h/5), gray: true)
  c.draw(image, in: CGRect(x: 0, y: 0, width: c.width, height: c.height))
  let light = gray(c.makeImage()!, w, h)
  return Outline(w: w, h: h, p: zip(gray(image, w, h), light).map { $0 - $1 })
}

/// How well two stills match, 1 at best. Each small block finds its own place near where it was, so a phone in
/// the hand or a page that curls still matches. The score is the one a quarter of the way up from the worst block:
/// when one page of two has turned, half the blocks still match.
func alike(_ a: Outline, _ b: Outline, across: Range<Int> = 0..<200) -> Float {
  let size = 25, reach = 10, n = Float(size * size)
  guard a.h == b.h else { return 0 }
  var scores: [Float] = []
  a.p.withUnsafeBufferPointer { p in b.p.withUnsafeBufferPointer { q in
    for top in stride(from: reach, through: a.h - reach - size, by: 20) { for left in stride(from: reach, through: a.w - reach - size, by: size) where across.contains(left + size / 2) {
      var sum: Float = 0, squares: Float = 0
      for y in top..<top+size { for x in left..<left+size { let u = p[y*a.w+x]; sum += u; squares += u*u } }
      let mean = sum / n, spread = squares - sum * mean
      if spread < 16 * n { continue }                              // bare paper or table: nothing to match
      var best: Float = -1
      for dy in -reach...reach { for dx in -reach...reach {
        var ab: Float = 0, bs: Float = 0, bb: Float = 0
        for y in top..<top+size {
          let i = y*a.w, j = (y+dy)*a.w + dx
          for x in left..<left+size { let v = q[j+x]; ab += (p[i+x] - mean) * v; bs += v; bb += v*v }
        }
        best = max(best, ab / max(1, spread * (bb - bs*bs/n)).squareRoot())
      } }
      scores.append(best)
    } }
  } }
  return scores.count > 4 ? scores.sorted()[scores.count / 4] : 1
}

/// Where the fold is, as a share of the width: the steepest step from light to dark or back that runs the height of the spread.
/// Print steps both ways and cancels out. Near the middle counts for more, and a flat scan with no such step is cut there.
func fold(_ image: CGImage) -> Double {
  let w = 640, h = 360, p = gray(image, w, h), rows = Array(stride(from: h * 12 / 100, to: h * 86 / 100, by: 2))
  var best = (score: Float(0.5), at: 0.5)
  for tilt in stride(from: -24, through: 24, by: 3) { for x in w * 40 / 100 ..< w * 62 / 100 {
    var way: Float = 0, size: Float = 0
    for y in rows {
      let i = y * w + x + tilt * (y - h/2) / h, d = max(-25, min(25, p[i+2] - p[i-2]))
      size += d; if abs(d) > 1 { way += d > 0 ? 1 : -1 }
    }
    let score = (abs(way) + abs(size) / 25) / Float(rows.count) - 4 * abs(Float(x) / Float(w) - 0.5)
    if score > best.score { best = (score, Double(x) / Double(w)) }
  } }
  return best.at
}

/// The best moment for each page of a spread: a hand rests on one page while the other lifts.
struct Spread {
  var fullest: Still, left: Still, right: Still
  init(_ s: Still) { fullest = s; left = s; right = s }
  /// The most letters win, and between two that read alike the sharper.
  static func better(_ a: Still, _ b: Still, _ side: KeyPath<Still, Int>) -> Still {
    let x = Double(a[keyPath: side]), y = Double(b[keyPath: side])
    return abs(x - y) <= 0.005 * max(x, y) ? (a.sharp >= b.sharp ? a : b) : x > y ? a : b
  }
  mutating func add(_ s: Spread) {
    if s.fullest.count > fullest.count { fullest = s.fullest }
    left = Self.better(left, s.left, \.left); right = Self.better(right, s.right, \.right)
  }
}

func movie(_ url: URL, _ keep: (CGImage, CGImage?) -> Void) async throws {
  let asset = AVURLAsset(url: url), end = try await asset.load(.duration).seconds
  let from = AVAssetImageGenerator(asset: asset), near = CMTime(value: 1, timescale: 30)
  from.appliesPreferredTrackTransform = true
  from.requestedTimeToleranceBefore = near; from.requestedTimeToleranceAfter = near
  // A spread is a run of moments that match. One that matches nothing beside it is a page turning.
  var run: [Still] = [], fullest = 0, held: Spread?, unread = 0
  func write() async throws {
    guard let h = held else { return }
    keep(try await from.image(at: h.left.time).image, h.left.time == h.right.time ? nil : try await from.image(at: h.right.time).image)
  }
  func close() async throws {
    defer { run = []; fullest = 0 }
    guard run.count > 1 else { return }
    // At the ends of a run a page can still be in the air, with print of its own. The middle shows the spread lying still.
    let calm = run[run.count / 2]; var found = Spread(calm)
    // Each page is judged alone: under a lifted photo the next page's print shows, and it would win on letters.
    func still(_ s: Still, _ page: Range<Int>) -> Bool { min(alike(calm.outline, s.outline, across: page), alike(s.outline, calm.outline, across: page)) >= 0.5 }
    for s in run {
      let left = still(s, 0..<100), right = still(s, 100..<200)
      if left { found.left = Spread.better(found.left, s, \.left) }
      if right { found.right = Spread.better(found.right, s, \.right) }
      if left, right, s.count > found.fullest.count { found.fullest = s }
    }
    if let h = held, same(h.fullest, found.fullest) { held!.add(found); return }
    try await write(); held = found
  }
  let times = stride(from: 1.0/6, to: end, by: 1.0/3).map { CMTime(seconds: $0, preferredTimescale: 600) }
  for start in stride(from: 0, to: times.count, by: 8) {
    let stills = try await withThrowingTaskGroup(of: (Int, Still?).self) { tasks in
      for i in start..<min(start + 8, times.count) {
        tasks.addTask {
          guard let image = try? await from.image(at: times[i]).image else { return (i, nil) }
          return (i, try await still(image, times[i]))
        }
      }
      return try await tasks.reduce(into: [(Int, Still?)]()) { $0.append($1) }.sorted { $0.0 < $1.0 }
    }
    unread += stills.count { $0.1 == nil }
    for case let (_, s?) in stills {
      if let last = run.last, !same(run[fullest], s), !same(last, s) { try await close() }
      run.append(s)
      if s.count > run[fullest].count { fullest = run.count - 1 }
    }
  }
  try await close(); try await write()
  if unread > 0 { print("\(url.lastPathComponent): \(unread) of \(times.count) moments could not be read") }
}

func gather(_ work: URL, _ files: [URL], numbersAt: String) async throws {
  try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
  if FileManager.default.fileExists(atPath: work.appendingPathComponent("001.jpg").path) { fail("\(work.path) already holds a book: use a new folder") }
  var n = 0, strips: [(Int, CGImage)] = [], sheet = 0
  func flush() {
    if strips.isEmpty { return }
    sheet += 1
    let w = 2400, rows = strips.map { $0.1.height * (w - 160) / $0.1.width }, c = canvas(w, rows.reduce(0) { $0 + $1 + 8 })
    var y = c.height
    for ((k, strip), h) in zip(strips, rows) {
      y -= h + 8
      c.draw(strip, in: CGRect(x: 160, y: y, width: w - 160, height: h))
      label("#\(k)", c, 10, y + h/2 - 30, 52)
    }
    save(c.makeImage()!, work.appendingPathComponent(String(format: "numbers-%02d.jpg", sheet))); strips = []
  }
  func keep(_ image: CGImage, _ right: CGImage? = nil) {
    n += 1
    save(image, work.appendingPathComponent(String(format: "%03d.jpg", n)))
    func edge(_ i: CGImage, _ from: Double, _ to: Double) -> CGImage {
      let w = Double(i.width), h = i.height * 14 / 100
      return i.cropping(to: CGRect(x: w * from, y: numbersAt == "top" ? 0 : Double(i.height - h), width: w * (to - from), height: Double(h)))!
    }
    if let right {
      save(right, work.appendingPathComponent(String(format: "%03d-right.jpg", n)))
      let l = edge(image, 0, fold(image)), r = edge(right, fold(right), 1), c = canvas(l.width + r.width, l.height)
      c.draw(l, in: CGRect(x: 0, y: 0, width: l.width, height: l.height)); c.draw(r, in: CGRect(x: l.width, y: 0, width: r.width, height: r.height))
      strips.append((n, c.makeImage()!))
    } else { strips.append((n, edge(image, 0, 1))) }
    if strips.count == 10 { flush() }
  }
  for file in files {
    let first = n
    switch file.pathExtension.lowercased() {
    case "mov", "mp4", "m4v": try await movie(file) { keep($0, $1) }
    case "pdf":
      guard let pdf = PDFDocument(url: file) else { fail("cannot read \(file.path)") }
      for i in 0..<pdf.pageCount {
        let page = pdf.page(at: i)!, size = page.bounds(for: .cropBox).size, turned = page.rotation % 180 != 0
        let w = turned ? size.height : size.width, h = turned ? size.width : size.height, scale = 3000 / max(w, h)
        let c = canvas(Int(w * scale), Int(h * scale)); c.scaleBy(x: scale, y: scale)
        page.draw(with: .cropBox, to: c); keep(c.makeImage()!)
      }
    default: keep(load(file))
    }
    print("\(file.lastPathComponent): #\(first + 1) to #\(n)")
  }
  flush()
  if n == 0 { fail("no stills came out of these files") }
  print("\(n) stills in \(work.path), \(sheet) sheets of page numbers")
}

func file(_ work: URL, _ book: URL, middle: Double?) async throws {
  guard let list = try? String(contentsOf: work.appendingPathComponent("numbers.txt"), encoding: .utf8) else { fail("write \(work.path)/numbers.txt first") }
  var rows: [(Int, [String])] = []
  for line in list.split(separator: "\n") {
    let p = line.replacingOccurrences(of: "#", with: "").split(separator: " ").map(String.init)
    guard (2...3).contains(p.count), let k = Int(p[0]) else { fail("numbers.txt: cannot read the line \"\(line)\"") }
    rows.append((k, Array(p[1...])))
  }
  // A page whose number is hidden takes it from the page beside it, then from the stills on both sides.
  for i in rows.indices where rows[i].1.count == 2 {
    if rows[i].1[0] == "-", let r = Int(rows[i].1[1]) { rows[i].1[0] = String(r - 1) }
    if rows[i].1[1] == "-", let l = Int(rows[i].1[0]) { rows[i].1[1] = String(l + 1) }
  }
  for i in rows.indices.dropFirst().dropLast() where rows[i].1.allSatisfy({ $0 == "-" }) {
    if let before = Int(rows[i-1].1.last!), let after = Int(rows[i+1].1.first!), after - before == rows[i].1.count + 1 {
      rows[i].1 = (1...rows[i].1.count).map { String(before + $0) }
    }
  }
  let pages = book.appendingPathComponent("pages"), fm = FileManager.default
  try fm.createDirectory(at: pages, withIntermediateDirectories: true)
  var seen: [String: (still: Int, letters: Int)] = [:], order: [Int] = [], thin: [(String, CGImage)] = [], unfiled: [Int] = [], count = 0
  for (k, names) in rows {
    let image = load(work.appendingPathComponent(String(format: "%03d.jpg", k)))
    // The right page has a still of its own when it was seen better at another moment.
    let own = work.appendingPathComponent(String(format: "%03d-right.jpg", k)), beside = names.count == 2 && fm.fileExists(atPath: own.path) ? load(own) : image
    for (side, name) in names.enumerated() {
      if name == "x" { continue }
      if name == "-" { unfiled.append(k); continue }
      if name.contains("/") { fail("numbers.txt: \(name) is not a page") }
      if let number = Int(name) { if let last = order.last, number < last - 1 { print("page \(name) on #\(k) comes after page \(last): check both numbers") }; order.append(number) }
      var page = side == 0 ? image : beside
      if names.count == 2 {                                        // a little past the fold, so a curled line keeps its end
        let cut = middle ?? fold(page), w = Double(page.width), from = side == 0 ? 0 : w * (cut - 0.02), to = side == 0 ? w * (cut + 0.02) : w
        page = page.cropping(to: CGRect(x: from, y: 0, width: to - from, height: Double(page.height)))!
      }
      let stem = Int(name).map { String(format: "%04d", $0) } ?? name, words = try await text(page)
      let place = pages.appendingPathComponent(stem + ".jpg")
      if let other = seen[stem] {
        let keep = words.count > other.letters ? k : other.still
        if k - other.still > 3 { print("page \(name) is on both #\(other.still) and #\(k): filmed twice, or one number is misread. Kept #\(keep), which has more text.") }
        if keep != k { continue }
        thin.removeAll { $0.0 == stem }; count -= 1
      }
      if fm.fileExists(atPath: place.path), seen[stem] == nil {
        let old = work.appendingPathComponent(stem + "-before.jpg")
        if !fm.fileExists(atPath: old.path) {                      // the first copy kept is the book's own, not one from this run
          try fm.moveItem(at: place, to: old)
          try? fm.moveItem(at: pages.appendingPathComponent(stem + ".txt"), to: work.appendingPathComponent(stem + "-before.txt"))
        }
        print("page \(name) was in the book already. The new picture and text replace it, and the old ones are \(old.path) and its .txt")
      }
      save(page, place)
      try words.write(to: pages.appendingPathComponent(stem + ".txt"), atomically: true, encoding: .utf8)
      if words.split(whereSeparator: \.isWhitespace).count < 25 { thin.append((stem, page)) }
      seen[stem] = (k, words.count); count += 1
    }
  }
  print("\(count) pages filed in \(pages.path)")
  if let low = order.min(), let high = order.max() {
    let gaps = (low...high).filter { !fm.fileExists(atPath: pages.appendingPathComponent(String(format: "%04d.jpg", $0)).path) }
    print("missing between \(low) and \(high):", gaps.isEmpty ? "none" : gaps.map(String.init).joined(separator: " "))
  }
  for start in stride(from: 0, to: thin.count, by: 40) {
    let some = thin[start..<min(start + 40, thin.count)], w = 240, h = 340, c = canvas(8 * w, (some.count + 7) / 8 * h)
    for (i, (name, page)) in some.enumerated() {
      let x = i % 8 * w, y = c.height - (i / 8 + 1) * h, fit = min(Double(w - 8) / Double(page.width), 300 / Double(page.height))
      c.draw(page, in: CGRect(x: Double(x + 4), y: Double(y + 36), width: Double(page.width) * fit, height: Double(page.height) * fit))
      label(name, c, x + 4, y + 2, 28)
    }
    let sheet = work.appendingPathComponent("little-text-\(start / 40 + 1).jpg")
    save(c.makeImage()!, sheet); print("pages with little or no text, each a picture or a bad shot: look at \(sheet.path)")
  }
  if !unfiled.isEmpty { print("not filed, no page number: #" + unfiled.map(String.init).joined(separator: " #")) }
}

var args = Array(CommandLine.arguments.dropFirst())
func option(_ name: String) -> String? {
  guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
  defer { args.removeSubrange(i...i+1) }
  return args[i+1]
}
let numbersAt = option("--numbers") ?? "bottom", middle = option("--middle").flatMap(Double.init)
let paths = args.dropFirst().map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath) }
switch args.first {
case "gather" where paths.count >= 2: try await gather(paths[0], Array(paths.dropFirst()), numbersAt: numbersAt)
case "file" where paths.count == 2: try await file(paths[0], paths[1], middle: middle)
default: fail("usage: pages.swift gather WORK FILE... [--numbers top] | file WORK BOOK [--middle 0.47]")
}
