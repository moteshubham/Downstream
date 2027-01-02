# Downstream

Downstream is a SwiftUI app for saving videos, MP3 audio, transcripts and YouTube playlists on a Mac. It runs [yt-dlp](https://github.com/yt-dlp/yt-dlp) for you. Choose a smaller file for a quick review or a higher resolution for editing, then queue more links while the first download runs. The app remembers your quality and folder so you can skip typing Terminal commands for each video.

## Download a video or playlist

1. Paste a public video link or drag it from Safari into the link field. Check the thumbnail, title, channel and duration when available. For a batch, separate links with spaces or new lines.
2. Choose **Video** (default), **Audio (MP3)**, **Transcript (.txt)** or **Video + Transcript**. Choose **Quality** for video and **Save to** for any output. The defaults are 720p and `~/Downloads/YT-DLP`.
3. Click **Download**. Use **Add to Queue** for more links. Each entry keeps the settings you chose when adding it.
4. Follow progress, cancel an active job or remove a waiting one. Open **Playlist results** to see saved and skipped videos, or **Show in Finder** to locate the output.

Keep the main window open while downloading. Closing it cancels active work and clears waiting jobs. The queue and results live in memory for this session.

## Copy or save a transcript

Use **Copy Transcript** in a single video preview to paste the text into a chat or notes without saving a file. You can also copy from saved results. Transcript-only jobs skip the video transfer. Each playlist entry gets its own caption check.

Downstream reads existing VTT or SRT captions in English, then Hindi, then Marathi, preferring creator tracks within each language. Automatic tracks can include translations. **No caption** means no supported track was found. A missing or failed transcript leaves the video intact. The app does not transcribe audio.

## What gets saved

- **Playlists.** A YouTube watch link with a `list` parameter selects the playlist. The preview shows the first video's thumbnail and the count when available. Downstream creates a folder named after the playlist and numbers files in source order. Standard YouTube playlists can download two entries at once.
- **Audio (MP3).** Click **Download MP3** to save audio alone. Downstream prefers an audio-only stream and uses FFmpeg to extract audio from a combined stream when needed. Playlists produce one MP3 per entry.
- **Quality.** Choose 144p through 2160p or **Best available**. Within preferred streams, Downstream favors the highest resolution up to your target, then the lowest higher option. A missing resolution alone won't skip a video.
- **Playback.** Downstream prefers H.264 and AAC and requests MP4. Other codecs can appear when a site offers limited formats. Remuxing changes the container and preserves the codecs.
- **Names.** A typical file is `Lesson [1280x720].mp4`. If that name is taken, the next copy gets ` (2)` before the extension.

## Build and run on macOS

The build targets macOS 27 or later. Use Apple's Command Line Tools with a macOS 27 SDK and Swift 6.4 or later. Install the tools with `xcode-select --install` if needed. With Homebrew available, run the following commands.

```sh
brew install yt-dlp ffmpeg deno
git clone https://github.com/moteshubham/Downstream.git
cd Downstream
./build.sh
open Downstream.app
```

The script builds for your Mac's architecture and signs the bundle locally. To install, quit Downstream after downloads finish and move the built app into Applications. To update a source checkout, run `git pull --ff-only`, rebuild and replace the installed copy.

## Troubleshooting

- If the app can't find yt-dlp, check for it in `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin` or `/bin`. FFmpeg merges streams and Deno helps yt-dlp handle YouTube's JavaScript challenges.
- Site support depends on the installed yt-dlp version and public access. Expand **Details** for the original error. If a site changes, run `brew upgrade yt-dlp`. Downstream ignores Terminal's yt-dlp config and supplies its own options.
- Interrupted or failed transfers can leave hidden `.downstream-*` folders in the destination.

Click the version button for [release notes](CHANGELOG.md). For development, start with the [project map](PROJECT_MAP.md) and [contributor instructions](AGENTS.md).
