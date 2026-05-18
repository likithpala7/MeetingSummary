import Foundation
import GRDB

@MainActor
final class ConversationRepository: ObservableObject {
    @Published private(set) var conversations: [ConversationSummary] = []
    @Published private(set) var todayTasks: [TaskWithConversation] = []

    private let dbQueue: DatabaseQueue
    private let encoder = JSONEncoder()

    init() throws {
        dbQueue = try AppDatabase.open()
        try refresh()
    }

    func save(response: AnalyzeResponse, duration: TimeInterval) throws -> ConversationSummary {
        let conversationId = UUID().uuidString
        let title = Self.makeTitle(from: response)
        let analysisData = try encoder.encode(response.analysis)
        let analysisJSON = String(data: analysisData, encoding: .utf8) ?? "{}"

        let conversation = ConversationRecord(
            id: conversationId,
            title: title,
            capturedAt: Date(),
            durationSeconds: Int(duration.rounded()),
            transcript: response.transcript,
            analysisJSON: analysisJSON
        )

        let tasks = response.analysis.tasks.map {
            TaskRecord(
                id: UUID().uuidString,
                conversationId: conversationId,
                task: $0.task,
                owner: $0.owner,
                deadline: $0.deadline,
                isDone: false
            )
        }
        let decisions = response.analysis.decisions.map {
            DecisionRecord(id: UUID().uuidString, conversationId: conversationId, text: $0)
        }
        let openQuestions = response.analysis.openQuestions.map {
            OpenQuestionRecord(id: UUID().uuidString, conversationId: conversationId, text: $0)
        }

        try dbQueue.write { db in
            try conversation.insert(db)
            for task in tasks { try task.insert(db) }
            for decision in decisions { try decision.insert(db) }
            for question in openQuestions { try question.insert(db) }
        }

        try refresh()
        return ConversationSummary(
            conversation: conversation,
            tasks: tasks,
            decisions: decisions,
            openQuestions: openQuestions
        )
    }

    func refresh() throws {
        conversations = try dbQueue.read { db in
            let records = try ConversationRecord
                .order(Column("capturedAt").desc)
                .fetchAll(db)
            return try records.map { conversation in
                ConversationSummary(
                    conversation: conversation,
                    tasks: try TaskRecord
                        .filter(Column("conversationId") == conversation.id)
                        .order(Column("task").asc)
                        .fetchAll(db),
                    decisions: try DecisionRecord
                        .filter(Column("conversationId") == conversation.id)
                        .fetchAll(db),
                    openQuestions: try OpenQuestionRecord
                        .filter(Column("conversationId") == conversation.id)
                        .fetchAll(db)
                )
            }
        }
        todayTasks = Self.makeTodayTasks(from: conversations)
    }

    func toggleTaskDone(_ task: TaskRecord) throws {
        var updated = task
        updated.isDone.toggle()
        try dbQueue.write { db in
            try updated.update(db)
        }
        try refresh()
    }

    private static func makeTitle(from response: AnalyzeResponse) -> String {
        if let firstTask = response.analysis.tasks.first?.task, !firstTask.isEmpty {
            return firstTask
        }
        if let firstDecision = response.analysis.decisions.first, !firstDecision.isEmpty {
            return firstDecision
        }
        return "Conversation"
    }

    private static func makeTodayTasks(from conversations: [ConversationSummary]) -> [TaskWithConversation] {
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return conversations
            .filter { $0.conversation.capturedAt >= startOfToday }
            .flatMap { summary in
                summary.tasks
                    .filter { !$0.isDone }
                    .map { TaskWithConversation(task: $0, conversation: summary.conversation) }
            }
    }
}
