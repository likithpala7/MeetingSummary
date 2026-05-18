import Foundation
import GRDB

enum AppDatabase {
    static func open() throws -> DatabaseQueue {
        let fileManager = FileManager.default
        let appSupportURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directoryURL = appSupportURL.appendingPathComponent("ConversationCapture", isDirectory: true)
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let databaseURL = directoryURL.appendingPathComponent("conversations.sqlite")
        let dbQueue = try DatabaseQueue(path: databaseURL.path)
        try migrate(dbQueue)
        return dbQueue
    }

    private static func migrate(_ dbQueue: DatabaseQueue) throws {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("create_conversation_capture_tables") { db in
            try db.create(table: "conversations") { table in
                table.column("id", .text).primaryKey()
                table.column("title", .text).notNull()
                table.column("capturedAt", .datetime).notNull()
                table.column("durationSeconds", .integer).notNull()
                table.column("transcript", .text).notNull()
                table.column("analysisJSON", .text).notNull()
            }

            try db.create(table: "tasks") { table in
                table.column("id", .text).primaryKey()
                table.column("conversationId", .text).notNull()
                    .references("conversations", onDelete: .cascade)
                table.column("task", .text).notNull()
                table.column("owner", .text)
                table.column("deadline", .text)
                table.column("isDone", .boolean).notNull().defaults(to: false)
            }

            try db.create(table: "decisions") { table in
                table.column("id", .text).primaryKey()
                table.column("conversationId", .text).notNull()
                    .references("conversations", onDelete: .cascade)
                table.column("text", .text).notNull()
            }

            try db.create(table: "open_questions") { table in
                table.column("id", .text).primaryKey()
                table.column("conversationId", .text).notNull()
                    .references("conversations", onDelete: .cascade)
                table.column("text", .text).notNull()
            }
        }
        try migrator.migrate(dbQueue)
    }
}
