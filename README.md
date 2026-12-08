<p align="center"><img src="Support/Brand/banner.png" alt="Enliven: bring your Lock Screen to life" width="800"></p>

<h1 align="center">Enliven</h1>

<p align="center"><b>Bring your Lock Screen to life.</b><br>
Turn any short video into a Live Photo wallpaper that actually moves.<br>
A Mac app and a command-line tool: free, local, no account, no watermark.</p>

<p align="center"><a href="https://github.com/wajenaqv/enliven/releases/latest"><b>Download for Mac</b></a> · <a href="https://github.com/wajenaqv/enliven-ios"><b>Enliven for iPhone</b></a></p>

<p align="center"><img src="Support/Brand/demo.gif" alt="An iPhone Lock Screen wakes up and its wallpaper of glittering light starts to move" width="260"></p>

Drop videos on the **Enliven** app, pick each one's key photo, and click **Add to Photos**. Or, in Terminal:

```sh
enliven wave.mp4
```

That writes `wave-live.mov` and `wave-live.heic` next to the video and adds them to Photos as one Live Photo. Get it onto your iPhone (see [Getting it onto the iPhone](#getting-it-onto-the-iphone)), then: **Settings → Wallpaper → Add New Wallpaper → Photos**, pick it, and keep **Live** on. Wake the phone and it moves.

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

Enliven needs a Mac with macOS 13 or later, Apple silicon or Intel.

### Download the app

1. Download **Enliven-1.0.zip** from the [latest release](https://github.com/wajenaqv/enliven/releases/latest) and open it. You get **Enliven.app**.
2. Drag **Enliven.app** into your **Applications** folder.
3. Open it once the long way. Enliven isn't signed with a paid Apple developer certificate, so the first time, macOS says it can't check it for malware and won't open it. Then:
   - **macOS 15 or later:** click **Done**, open **System Settings → Privacy & Security**, scroll down to the message about Enliven, click **Open Anyway**, and confirm.
   - **macOS 13 or 14:** right-click (or Control-click) **Enliven** in Applications, choose **Open**, then **Open** again.

   Or, in Terminal: `xattr -dr com.apple.quarantine /Applications/Enliven.app`

   After that it opens like any other app.
4. The first time you click **Add to Photos**, macOS asks whether **Enliven** may add to your Photos library. Click **Allow**.

### Download the command-line tool

Download **enliven-cli-1.0.zip** from the [latest release](https://github.com/wajenaqv/enliven/releases/latest), open it, and in Terminal, from the folder it's in:

```sh
xattr -d com.apple.quarantine enliven   # lets macOS run a downloaded tool
sudo mv enliven /usr/local/bin/          # or anywhere on your PATH
```

The first time it adds to Photos, macOS asks for permission, in the name of the app you ran enliven from (Terminal, iTerm, …), not enliven's.

**Run it from Terminal or iTerm.** macOS asks the app that launched enliven for Photos access. Launched from an app that never asks for Photos, such as some code editors or AI coding apps, the import is refused or enliven is stopped with `abort`. Run it from a terminal app, use the Enliven app, or use `--no-import` and add the two files to Photos yourself.

### Build it yourself

You need the Xcode Command Line Tools (`xcode-select --install`). Full Xcode isn't needed.

```sh
git clone https://github.com/wajenaqv/enliven.git
cd enliven
Scripts/build-app.sh --install                  # builds Enliven.app and copies it to /Applications
swift build -c release --product enliven        # builds the command-line tool
cp .build/release/enliven /usr/local/bin/
```

An app you build yourself opens without the extra step. macOS may ask for Photos access again after each rebuild. `Scripts/build-app.sh --release` makes the two zips for a release, for Apple silicon and Intel.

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

### Getting it onto the iPhone

A Live Photo is two files, a photo and a movie, that only count as one while they travel together. Send it the Apple way:

- **iCloud Photos**: it syncs by itself. Open it on the phone and check for the **LIVE** label before setting it as wallpaper; if the label is missing, send it again one of the ways below.
- **AirDrop** from the Photos app on the Mac (Share → AirDrop).
- **Messages** from the Photos app (Share → Messages), sent as an iMessage (blue), then **Save Image** on the phone.
- **Shared Albums** in Photos, then **Save to Library** on the phone.

Google Drive, Dropbox, email or the Files app deliver a separate photo and video, and the Lock Screen won't move either.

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
