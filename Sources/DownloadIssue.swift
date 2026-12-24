import Foundation

enum DownloadIssue {
    static func explain(_ details: String) -> String {
        if details.hasPrefix("Can’t write to this folder") || details.hasPrefix("Couldn’t save the finished file") { return details }
        let reason = details.lowercased()
        func matches(_ terms: String...) -> Bool { terms.contains { reason.contains($0) } }
        if matches("private video", "private playlist") { return "This video or playlist is private. Access requires permission from the owner." }
        if matches("not available in your country", "geo-restricted") { return "The site restricts this video in your region." }
        if matches("sign in", "login", "cookies", "age-restricted", "log in") { return "The site requires sign-in or verification. Downstream uses public access." }
        if matches("unsupported url", "no video", "no media", "no formats found") { return "No downloadable video found. Try the direct video page or a video Pin." }
        if matches("404", "removed", "unavailable", "deleted") { return "The site couldn’t find this video or make it available. Check the link in your browser." }
        if matches("requested format", "format is not available") { return "The site offered no usable video stream. Try again later." }
        if matches("drm protected", "drm-protected") { return "The site protects this video with DRM." }
        if matches("403", "forbidden") { return "The site refused the download. Try a fresh public link." }
        if matches("429", "too many requests") { return "The site is limiting requests. Wait before retrying." }
        if matches("timeout", "timed out", "network", "resolve", "connection", "nodename") { return "Couldn’t reach the site. Check your connection and retry." }
        if matches("no space left", "disk full") { return "The destination is full. Free up space or choose another folder." }
        if matches("permission denied", "operation not permitted", "read-only", "unable to open for writing") { return "Can’t write to this folder. Choose a writable folder or allow access in System Settings." }
        if matches("ffmpeg", "postprocessing") { return "Couldn’t finish combining the media. Check FFmpeg and available disk space." }
        if matches("launch yt-dlp") { return details }
        return "Download failed. Check that the link opens a public video and try again."
    }
}
