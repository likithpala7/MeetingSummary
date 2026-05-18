import SwiftUI

struct DailyDigestView: View {
    @EnvironmentObject private var viewModel: AppViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.repository?.todayTasks.isEmpty ?? true {
                    ContentUnavailableView(
                        "Nothing due from today",
                        systemImage: "checklist.checked",
                        description: Text("Open tasks from today's conversations will appear here.")
                    )
                } else {
                    List {
                        ForEach(viewModel.repository?.todayTasks ?? []) { item in
                            Button {
                                viewModel.toggleTaskDone(item.task)
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: item.task.isDone ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.task.isDone ? .green : .secondary)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.task.task)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text(item.conversation.title)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        HStack {
                                            if let owner = item.task.owner, !owner.isEmpty {
                                                Label(owner, systemImage: "person")
                                            }
                                            if let deadline = item.task.deadline, !deadline.isEmpty {
                                                Label(deadline, systemImage: "calendar")
                                            }
                                        }
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Today")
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
