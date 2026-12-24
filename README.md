# Downstream

A native macOS video downloader written in Swift and SwiftUI, powered by your installed [yt-dlp](https://github.com/yt-dlp/yt-dlp).

Paste a video or YouTube playlist, choose a quality and destination, and download. Add more links while a download runs, or paste several links separated by spaces or new lines.

## Features

- Video previews with thumbnail, title, channel and duration when available.
- Quality preferences from 144p through 4K, plus Best available.
- Saved quality and destination preferences. The initial destination is `~/Downloads/YT-DLP`.
- A download queue with progress, cancellation, removal of waiting items and per-item results.
- Automatic folders and numbered videos for YouTube playlists.
- Two simultaneous downloads for standard YouTube playlists.
- Per-video quality fallback and continued playlist processing after a failure.
- H.264 video and AAC audio preferences, with MP4 output for Mac playback and editing.
- Filenames containing the title and resolution. Duplicate names receive a numeric suffix.
- Release notes accessible through the version button in the main window.

## Requirements

The current build targets **macOS 27 or later** and uses **Swift 6.4 or later**. Development has been verified on an Apple Silicon Mac with the Command Line Tools. Intel builds and older macOS versions have not been verified.

Install Apple's Command Line Tools if needed:

```sh
xcode-select --install
```

Install the runtime tools through Homebrew:

```sh
brew install yt-dlp ffmpeg deno
```

Downstream searches for yt-dlp in `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin` and `/bin`. FFmpeg combines streams, and Deno supports YouTube's JavaScript challenges.

## Build and run

```sh
git clone https://github.com/moteshubham/Downstream.git
cd Downstream
./build.sh
open Downstream.app
```

The build script compiles the application, generates its icon, bundles release notes and applies a local ad hoc signature. It produces `Downstream.app` in the repository root.

To install or update, quit Downstream and move the built app into Applications using Finder. Select Replace when updating an existing copy. Saved preferences use the same application identifier across builds.

The Swift package supports opening `Package.swift` in Xcode or running `swift build` for development. Use `./build.sh` to produce the complete app bundle with version metadata, icon and release notes.

## Use

1. Paste one or more video links.
2. Choose the preferred quality and destination.
3. Click Download. The input clears and the job moves into the queue.
4. Add further links with Add to Queue while the current job runs.
5. Review the result or use Show in Finder.

Each job retains the quality and folder selected when it was added. Jobs run in order. Standard YouTube playlists can process two videos at once inside a job.

The quality preference selects the highest available resolution at or below the target within preferred H.264 streams, then the lowest available higher resolution. Best available selects the highest resolution within the preferred codec. Codec availability varies by site. Fallback streams can use other codecs, and remuxing to MP4 does not convert the video codec.

YouTube may require a waiting period before a transfer begins. The app displays that wait. Transfer speed also depends on the source and your network.

## Tests

The smoke test uses two short, silent, locally generated video fixtures and an RSS playlist with an intentionally missing entry. It checks source detection, quality fallback and playlist continuation with correct numbering.

With Python 3, yt-dlp and FFmpeg available:

```sh
./Scripts/test.sh
```

The script starts a temporary loopback HTTP server and removes the downloaded test outputs on completion.

## Project layout

| Path | Purpose |
| --- | --- |
| `Sources/` | SwiftUI interface, queue, download workers and process integration |
| `Package.swift` | Swift package for development |
| `build.sh` | App bundle build and local signing |
| `Icon.swift` | App icon generation |
| `Tests/` | Smoke test and local video fixtures |
| `Scripts/test.sh` | Local test runner |
| `CHANGELOG.md` | Release history and build version source |
| `AGENTS.md` | Release instructions for coding agents |

## Releases

The latest heading in [CHANGELOG.md](CHANGELOG.md) supplies the version and build number during packaging. Versions follow `major.minor.patch`. Increase the build number for each published build and document user-visible changes.

## Current limitations

- The queue and results are kept for the current app session.
- Website support follows the installed yt-dlp version. Public video Pins and other supported sites may work, while private, unavailable or protected media can fail.
- The app uses `--ignore-config` and its own download options. Terminal yt-dlp configuration is separate.
- Downloads use temporary hidden folders inside the destination. Interrupted or failed downloads may leave temporary files there.
- Builds use local ad hoc signing. Distribution with Developer ID signing, notarization and automatic updates is not configured.

Keep yt-dlp current through Homebrew if a website changes its download behavior.
