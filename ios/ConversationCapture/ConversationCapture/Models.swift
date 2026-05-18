import Foundation
import GRDB

struct AnalyzeResponse: Codable {
    var transcript: String
    var analysis: ConversationAnalysis
}

struct ConversationAnalysis: Codable {
    var tasks: [ExtractedTask]
    var decisions: [String]
    var openQuestions: [String]

    enum CodingKeys: String, CodingKey {
        case tasks
        case decisions
        case openQuestions = "open_questions"
    }
}

struct ExtractedTask: Codable, Identifiable {
    var id = UUID()
    var task: String
    var owner: String?
    var deadline: String?

    enum CodingKeys: String, CodingKey {
        case task
        case owner
        case deadline
    }
}

struct ConversationRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    static let databaseTableName = "conversations"

    var id: String
    var title: String
    var capturedAt: Date
    var durationSeconds: Int
    var transcript: String
    var analysisJSON: String
}

struct TaskRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    static let databaseTableName = "tasks"

    var id: String
    var conversationId: String
    var task: String
    var owner: String?
    var deadline: String?
    var isDone: Bool
}

struct DecisionRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    static let databaseTableName = "decisions"

    var id: String
    var conversationId: String
    var text: String
}

struct OpenQuestionRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    static let databaseTableName = "open_questions"

    var id: String
    var conversationId: String
    var text: String
}

struct ConversationSummary: Identifiable {
    var id: String { conversation.id }
    var conversation: ConversationRecord
    var tasks: [TaskRecord]
    var decisions: [DecisionRecord]
    var openQuestions: [OpenQuestionRecord]
}

struct TaskWithConversation: Identifiable {
    var id: String { task.id }
    var task: TaskRecord
    var conversation: ConversationRecord
}
