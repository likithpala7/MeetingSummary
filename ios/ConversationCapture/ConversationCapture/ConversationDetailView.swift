import SwiftUI

struct ConversationDetailView: View {
    var summary: ConversationSummary

    var body: some View {
        List {
            Section("Tasks") {
                if summary.tasks.isEmpty {
                    Text("No tasks found")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(summary.tasks) { task in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.task)
                                .font(.body.weight(.medium))
                            HStack {
                                if let owner = task.owner, !owner.isEmpty {
                                    Label(owner, systemImage: "person")
                                }
                                if let deadline = task.deadline, !deadline.isEmpty {
                                    Label(deadline, systemImage: "calendar")
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Decisions") {
                if summary.decisions.isEmpty {
                    Text("No decisions found")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(summary.decisions) { decision in
                        Label(decision.text, systemImage: "checkmark.seal")
                    }
                }
            }

            Section("Open Questions") {
                if summary.openQuestions.isEmpty {
                    Text("No open questions found")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(summary.openQuestions) { question in
                        Label(question.text, systemImage: "questionmark.circle")
                    }
                }
            }

            Section("Transcript") {
                Text(summary.conversation.transcript)
                    .font(.callout)
                    .textSelection(.enabled)
            }
        }
        .navigationTitle(summary.conversation.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
