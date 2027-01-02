# Downstream project map

Downstream is a single SwiftUI executable. Swift manages the windows, queue, process lifecycle and final file placement. The installed yt-dlp handles site extraction and downloads, calling FFmpeg for media processing. Paths below follow a link from paste to Finder.

## From paste to saved file

| Where to start | Responsibility |
| --- | --- |
| [Downstream.swift](Sources/Downstream.swift) | Owns the draft `Transfer`, shared `DownloadQueue` and two windows. Main window disappearance and app termination stop work. |
| [ContentView.swift](Sources/ContentView.swift) · [LinkInput.swift](Sources/LinkInput.swift) · [LinkPreview.swift](Sources/LinkPreview.swift) | Safari URL drops, paste, output picker, folder panel, preview and clipboard actions. `@AppStorage` keys `quality` and `destination` hold preferences. |
| [Transfer.swift](Sources/Transfer.swift) | Draft edits cancel the previous inspection. All whitespace-separated tokens must parse. A single link triggers a simulated preview after 600 ms. For a job, `start` runs workers and combines their results. |
| [Video.swift](Sources/Video.swift) | URL validation, site labels, YouTube playlist detection and yt-dlp arguments. MP3 jobs use audio extraction and report the converted path. Change quality sorting, codecs, filename templates or preview fields here. |
| [DownloadQueue.swift](Sources/DownloadQueue.swift) | Creates a separate transfer per link with a folder, output mode and quality snapshot. Runs one queued job at a time. Completion and cancellation advance the queue. |
| [Downloader.swift](Sources/Downloader.swift) | Locates yt-dlp, passes arguments directly to Foundation `Process` and streams combined stdout and stderr as lines on a background queue. |
| [DownloadWorker.swift](Sources/DownloadWorker.swift) | Runs one process, parses lines into observable progress and metadata, saves files and feeds the playlist report. |
| [Transcript.swift](Sources/Transcript.swift) | Output modes, caption selection, URLSession fetch and VTT/SRT cleanup. |
| [DownloadDestination.swift](Sources/DownloadDestination.swift) | Creates a hidden staging directory per worker. Validates the source path and moves files exclusively, retrying collisions with numbered names. |
| [PlaylistReport.swift](Sources/PlaylistReport.swift) · [DownloadIssue.swift](Sources/DownloadIssue.swift) | Track each playlist entry and translate tool errors into user-facing messages. |
| [QueueView.swift](Sources/QueueView.swift) · [QueueItem.swift](Sources/QueueItem.swift) · [PlaylistResults.swift](Sources/PlaylistResults.swift) | Render active, waiting and finished jobs, worker progress, error details and Finder actions. |

## Changes that span files

- **Playlist order.** For YouTube list IDs beginning with `PL`, `Video` builds a direct playlist URL and `Transfer` starts odd and even workers. Other lists use one worker because positions can change. Keep `--playlist-items`, the index calculation in `PlaylistReport.consume` and the sorted merge in `Transfer.start` consistent.
- **Process output.** `Video.arguments` defines preview fields, `SIZE:`, `TITLE:`, `PROGRESS:` and `FILE:`. The worker replaces the staging path with the actual saved path before reporting it. Playlist positions and some status messages also depend on yt-dlp's human-readable output.
- **Captions.** Single previews and transcript jobs use `CAP:` JSON. Transcript-only uses `TEXT:` for the planned filename with `--skip-download`. Combined jobs fetch text after saving `FILE:`. The worker records each result before advancing.
- **Cancellation.** Queue, transfer and worker state run on the main actor. Canceling a transfer cancels its task and stops each child process. The queue advances explicitly on cancellation. A late completion could otherwise finish the next job.

## Build and test boundaries

[Package.swift](Package.swift) compiles `Sources/` for development. [build.sh](build.sh) independently compiles the Swift files, runs [Icon.swift](Icon.swift), generates the bundle metadata and embeds [CHANGELOG.md](CHANGELOG.md). [ReleaseNotes.swift](Sources/ReleaseNotes.swift) reads the packaged version and notes. Keep both build targets aligned.

[Scripts/test.sh](Scripts/test.sh) compiles [Smoke.swift](Tests/Smoke.swift) with the queue and its dependencies. A loopback server provides 360p and 720p HLS clips and an RSS playlist with a missing middle entry. The test adjusts arguments for RSS. It checks URL and text drops, pasteboard URL priority, MP3 stream isolation with ffprobe, preview, quality fallback, continuing after a 404, caption priority, text cleanup, file output, missing captions, queue transitions and rate limits. UI and live YouTube partitioning need separate checks.
