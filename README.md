# Enliven

Bring a short video to life as a Live Photo that the iPhone Lock Screen plays as a moving wallpaper. A Mac app and a command-line tool: free, local, no account, no watermark.

Drop videos on the **Enliven** app, pick each one's key photo, and click **Add to Photos**. Or, in Terminal:

```sh
enliven wave.mp4
```

That writes `wave-live.mov` and `wave-live.heic` next to the video and adds them to Photos as one Live Photo. With iCloud Photos it reaches your iPhone by itself. On the phone: **Settings → Wallpaper → Add New Wallpaper → Photos**, pick it, and keep **Live** on. Wake the phone and it moves.

## Why

Photos treats any still and video that share an identifier as a Live Photo. The Lock Screen's wallpaper editor is stricter. Unless the movie meets some extra, undocumented requirements, it says:

> **Motion Not Available**
> Motion from this Live Photo is not supported as a wallpaper.

Most video-to-Live-Photo converters leave those requirements out. Enliven writes them:

- 8-bit HEVC video (the Lock Screen rejects H.264), at most 1920 px on the long side, at most 5 seconds
- a `live-photo-info` timed-metadata track with one sample per frame, in the camera's own format
- a `still-image-time` sample at the key photo's frame, never in the first half second
- a key photo showing that same frame, with the movie's content identifier

## Install

You need a Mac with macOS 13 or later and the Xcode Command Line Tools (`xcode-select --install`). Full Xcode isn't needed.

```sh
git clone https://github.com/wajenaqv/enliven.git
cd enliven
```

### The app

```sh
Scripts/build-app.sh             # makes build/Enliven.app
Scripts/build-app.sh --install   # and copies it to /Applications
```

The first time it adds to Photos, macOS asks whether **Enliven** may add to your library. Because it's built and signed on your own Mac (ad hoc), macOS may ask again after you rebuild it.

### The command-line tool

```sh
swift build -c release --product enliven
cp .build/release/enliven /usr/local/bin/   # or anywhere on your PATH
```

The first time it adds to Photos, macOS asks for permission. It may list your terminal app rather than enliven. If the app you run it from can't use Photos at all (some editors and AI tools get stopped by macOS), use the Enliven app, or Terminal, or `--no-import` and drag the two files into Photos.

## Use the app

- **Drop videos** on the window (or on its Dock icon, or **File → Add Videos…**). Each becomes a row in the list. Drop several to do a batch.
- **Key photo pictures:** drop a PNG or JPEG along with a video to use it as that video's key photo instead of a frame from the video. It pairs by name: `wave.mp4` with `wave.png`; for AfterGlow downloads, `afterglow-<name>-duo-live-<cover|inner>.mp4` with `afterglow-<name>-duo-pair-<cover|inner>.png` or the same name without `afterglow-`. You can also pick one with **Choose…**.
- **Key photo at:** the slider sets which frame is the key photo, and the preview shows it. It starts on the last frame and never goes into the first half second. If you use your own picture, it should show the frame at this time.
- **Clip starts at** appears for videos longer than 5 seconds: the clip is the 5 seconds from there.
- **Add to Photos** makes the Live Photo, runs the same checks as `enliven --inspect` (green or red), and adds it to Photos only if they all pass. **Add All to Photos** in the toolbar does every row in turn.

The files it makes are kept in `~/Library/Application Support/Enliven`; **Show Files in Finder** opens them.

## Use the command line

```sh
enliven <video> [options]
```

| Option | What it does |
|---|---|
| `--still <picture>` | Use your own key photo (PNG or JPEG) instead of a frame from the video. It must show the frame at `--key` and have the video's shape. It may be larger, which makes the Home Screen sharper. |
| `--key <seconds>` | Where in the clip the key photo is. Default: the middle. Moved to 0.5 s if earlier, since the Lock Screen refuses a key photo in the first third of a second. |
| `--from <seconds>` | Where the clip starts in the video. Default 0. |
| `--length <seconds>` | How long the clip is, at most 5. Default: the rest of the video, up to 5. |
| `--out <folder>` | Where the two files go. Default: the video's folder. |
| `--no-import` | Only write the files. Add them to Photos yourself by dragging both into Photos together. |

Check a Live Photo you already have:

```sh
enliven --inspect wave-live.mov wave-live.heic
```

### Tips

- **The key photo is what you see most.** The Lock Screen shows it while locked and the Home Screen shows it always, so put the frame you like best at `--key`.
- **About 3 seconds** with the key photo in the middle is what the camera makes, and works well.
- **Make the video the shape of your screen**, so iOS doesn't crop it more than you want. It is scaled to fit 1920 px, never cropped.
- If the motion still doesn't show, check that **Low Power Mode** and **Settings → Accessibility → Motion → Reduce Motion** are off.

## How it's built

`EnlivenKit` (in `Sources/EnlivenKit`) does the conversion and the checks. The `enliven` command (`Sources/enliven`) and the app (`Sources/EnlivenApp`, SwiftUI) both use it. `Scripts/build-app.sh` builds the app with SwiftPM and wraps it in a bundle with `Support/App-Info.plist`, which carries `NSPhotoLibraryAddUsageDescription`.

## Credits

Apple doesn't document what the Lock Screen needs. The metadata layout and the camera's reference values were measured on an iPhone by [LivePaper](https://github.com/Yuyang16Z/LivePaper) and written down by [Glitter Live](https://github.com/BuddhaNag12/glitter-live), both MIT. Enliven follows their method in its own code; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). It was made to put [AfterGlow](https://afterglow.heywajih.com)'s wallpapers on a phone.

MIT licence.
