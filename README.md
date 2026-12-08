# livewall

Turn a short video into a Live Photo that the iPhone Lock Screen plays as a moving wallpaper. A command-line tool for macOS: free, local, no app, no watermark.

```sh
livewall wave.mp4
```

That writes `wave-live.mov` and `wave-live.heic` next to the video and adds them to Photos as one Live Photo. Get it onto your iPhone (see [Getting it onto the iPhone](#getting-it-onto-the-iphone)), then: **Settings → Wallpaper → Add New Wallpaper → Photos**, pick it, and keep **Live** on. Wake the phone and it moves.

## Why

Photos treats any still and video that share an identifier as a Live Photo. The Lock Screen's wallpaper editor is stricter. Unless the movie meets some extra, undocumented requirements, it says:

> **Motion Not Available**
> Motion from this Live Photo is not supported as a wallpaper.

Most video-to-Live-Photo converters leave those requirements out. livewall writes them:

- 8-bit HEVC video (the Lock Screen rejects H.264), at most 1920 px on the long side, at most 5 seconds
- a `live-photo-info` timed-metadata track with one sample per frame, in the camera's own format
- a `still-image-time` sample at the key photo's frame, never in the first half second
- a key photo showing that same frame, with the movie's content identifier

## Install

You need a Mac with the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/wajenaqv/livewall.git
cd livewall
swift build -c release
cp .build/release/livewall /usr/local/bin/   # or anywhere on your PATH
```

The first time it adds to Photos, macOS asks for permission, in the name of the app you ran livewall from (Terminal, iTerm, …), not livewall's.

**Run it from Terminal or iTerm.** macOS asks the app that launched livewall for Photos access. Launched from an app that never asks for Photos, such as some code editors or AI coding apps, the import is refused or livewall is stopped with `abort`. Run it from a terminal app, or use `--no-import` and add the two files to Photos yourself.

## Use

```sh
livewall <video> [options]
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
livewall --inspect wave-live.mov wave-live.heic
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

## Credits

Apple doesn't document what the Lock Screen needs. The metadata layout and the camera's reference values were measured on an iPhone by [LivePaper](https://github.com/Yuyang16Z/LivePaper) and written down by [Glitter Live](https://github.com/BuddhaNag12/glitter-live), both MIT. livewall follows their method in its own code; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). It was made to put [AfterGlow](https://afterglow.heywajih.com)'s wallpapers on a phone.

MIT licence.
