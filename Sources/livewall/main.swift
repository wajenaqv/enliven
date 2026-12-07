// livewall: turns a short video into a Live Photo that the iPhone Lock Screen plays as a moving
// wallpaper, and adds it to Photos. `livewall --help` for how to use it.
import AVFoundation
import Foundation

let help = """
    livewall: make a Live Photo the iPhone Lock Screen will play as a wallpaper.

      livewall <video> [options]

      --still <picture>   the key photo: a PNG or JPEG of the frame the clip shows at --key
                          (same shape as the video, may be larger). Without it, the frame is
                          taken from the video.
      --key <seconds>     where in the clip the key photo is. Default: the middle. Never in the
                          first 0.5 s, which the Lock Screen refuses.
      --from <seconds>    where the clip starts in the video. Default 0.
      --length <seconds>  how long the clip is, at most 5. Default: the rest of the video, up to 5.
      --out <folder>      where the key photo and the movie go. Default: the video's folder.
      --no-import         only write the files; don't add the Live Photo to Photos.

      livewall --inspect <movie.mov> [<photo.heic>]
                          check a Live Photo's movie (and key photo) for what the Lock Screen needs.

    The movie is 8-bit HEVC at 30 frames a second, at most 1920 px on its long side.
    """

func warn(_ text: String) { FileHandle.standardError.write(Data("livewall: \(text)\n".utf8)) }
func fail(_ text: String) -> Never { warn(text); exit(1) }

var args = Array(CommandLine.arguments.dropFirst())
if args.isEmpty || args.contains("--help") || args.contains("-h") { print(help); exit(args.isEmpty ? 2 : 0) }

if args.first == "--inspect" {
    guard args.count >= 2 else { fail("--inspect needs a movie") }
    let ok = await Inspect.run(movie: URL(fileURLWithPath: args[1]), photo: args.count > 2 ? URL(fileURLWithPath: args[2]) : nil)
    exit(ok ? 0 : 1)
}

var video: URL?
var still: URL?
var key: Double?
var from = 0.0
var length: Double?
var out: URL?
var importing = true
func value(_ i: inout Int) -> String {
    i += 1
    guard i < args.count else { fail("\(args[i - 1]) needs a value") }
    return args[i]
}
func number(_ i: inout Int) -> Double {
    let name = args[i], text = value(&i)
    guard let n = Double(text), n >= 0 else { fail("\(name) takes a number of seconds, not \(text)") }
    return n
}
var i = 0
while i < args.count {
    switch args[i] {
    case "--still": still = URL(fileURLWithPath: value(&i))
    case "--key": key = number(&i)
    case "--from": from = number(&i)
    case "--length": length = number(&i)
    case "--out": out = URL(fileURLWithPath: value(&i), isDirectory: true)
    case "--no-import": importing = false
    case let a where a.hasPrefix("--"): fail("unknown option \(a) (see --help)")
    default:
        guard video == nil else { fail("one video at a time (got \(video!.lastPathComponent) and \(args[i]))") }
        video = URL(fileURLWithPath: args[i])
    }
    i += 1
}
guard let video else { fail("which video? (see --help)") }
guard FileManager.default.fileExists(atPath: video.path) else { fail("no such file: \(video.path)") }
if let still, !FileManager.default.fileExists(atPath: still.path) { fail("no such file: \(still.path)") }

do {
    let clip = try await Clip.load(video, from: from, length: length)
    let folder = out ?? video.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let base = folder.appendingPathComponent(video.deletingPathExtension().lastPathComponent + "-live")
    let id = UUID().uuidString
    let frame = clip.keyFrame(at: key)
    if let key, abs(Double(frame) / Double(Clip.fps) - key) > 0.02 {
        warn("key photo moved to \(fmt(Double(frame) / Double(Clip.fps))) s (it can't be in the first 0.5 s or past the end)")
    }
    let movie = base.appendingPathExtension("mov")
    let keyTime = try await Movie.write(clip, keyFrame: frame, id: id, to: movie)
    let photo = try await Still.write(clip, at: keyTime, from: still, id: id, to: base)
    print("""
        movie:     \(movie.path)  (\(Int(clip.size.width)) × \(Int(clip.size.height)), \(fmt(clip.duration.seconds)) s, HEVC)
        key photo: \(photo.path)  (at \(fmt(keyTime.seconds)) s)
        """)
    if importing {
        try await Library.add(photo: photo, movie: movie)
        print("Added to Photos as a Live Photo. On the iPhone: Settings → Wallpaper → Add New Wallpaper → Photos.")
    }
} catch {
    fail("\(error)")
}
