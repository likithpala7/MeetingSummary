import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var viewModel: AppViewModel

    var body: some View {
        NavigationStack {
            Group {
                if let repository = viewModel.repository, repository.conversations.isEmpty {
                    ContentUnavailableView(
                        "No conversations yet",
                        systemImage: "text.bubble",
                        description: Text("Record a conversation to build your work memory.")
                    )
                } else {
                    List {
                        ForEach(viewModel.repository?.conversations ?? []) { summary in
                            NavigationLink {
                                ConversationDetailView(summary: summary)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(summary.conversation.title)
                                        .font(.headline)
                                        .lineLimit(1)
                                    Text(summary.conversation.capturedAt, style: .date)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("\(summary.tasks.count) tasks, \(summary.decisions.count) decisions")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                Button {
                    viewModel.refreshHistory()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
    }
}
