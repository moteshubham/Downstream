import SwiftUI

struct QueueView: View {
    let queue: DownloadQueue

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Downloads").font(.headline)
                if !queue.waiting.isEmpty {
                    Text("\(queue.waiting.count) waiting").foregroundStyle(.secondary)
                }
                Spacer()
                if !queue.finished.isEmpty {
                    Button("Clear Finished") { queue.finished.removeAll() }.buttonStyle(.link)
                }
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if let job = queue.active {
                        QueueItem(job: job, action: "Cancel", perform: queue.cancelActive)
                    }
                    ForEach(queue.waiting) { job in
                        QueueItem(job: job, action: "Remove") {
                            queue.waiting.removeAll { $0 === job }
                        }
                    }
                    ForEach(queue.finished) { job in
                        QueueItem(job: job, action: nil, perform: {})
                    }
                }.padding(.trailing, 10)
            }.frame(height: 205)
        }
    }
}
