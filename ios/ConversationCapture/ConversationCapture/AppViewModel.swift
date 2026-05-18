import Foundation
import Combine

@MainActor
final class AppViewModel: ObservableObject {
    @Published var repository: ConversationRepository?
    @Published var recorder = AudioRecorder()
    @Published var isProcessing = false
    @Published var errorMessage: String?
    @Published var latestConversation: ConversationSummary?

    private var pendingAudioURL: URL?
    private var pendingDuration: TimeInterval = 0
    private var cancellables = Set<AnyCancellable>()

    init() {
        recorder.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.objectWillChange.send()
                }
            }
            .store(in: &cancellables)

        do {
            repository = try ConversationRepository()
        } catch {
            errorMessage = "Could not open local database: \(error.localizedDescription)"
        }
    }

    func startRecording() async {
        errorMessage = nil
        let granted = await recorder.requestPermission()
        guard granted else {
            errorMessage = "Microphone permission is required to record conversations."
            return
        }

        do {
            pendingAudioURL = try recorder.start()
        } catch {
            errorMessage = "Could not start recording: \(error.localizedDescription)"
        }
    }

    func stopAndProcess(backendBaseURL: String) async {
        pendingDuration = recorder.stop()
        await processPendingAudio(backendBaseURL: backendBaseURL)
    }

    func retryProcessing(backendBaseURL: String) async {
        await processPendingAudio(backendBaseURL: backendBaseURL)
    }

    func discardPendingAudio() {
        if let pendingAudioURL {
            try? FileManager.default.removeItem(at: pendingAudioURL)
        }
        pendingAudioURL = nil
        pendingDuration = 0
        errorMessage = nil
    }

    func refreshHistory() {
        do {
            try repository?.refresh()
        } catch {
            errorMessage = "Could not refresh history: \(error.localizedDescription)"
        }
    }

    func toggleTaskDone(_ task: TaskRecord) {
        do {
            try repository?.toggleTaskDone(task)
        } catch {
            errorMessage = "Could not update task: \(error.localizedDescription)"
        }
    }

    private func processPendingAudio(backendBaseURL: String) async {
        guard let pendingAudioURL else {
            errorMessage = "No recording is available to process."
            return
        }
        guard let repository else {
            errorMessage = "Local storage is not available."
            return
        }

        isProcessing = true
        errorMessage = nil
        defer { isProcessing = false }

        do {
            let response = try await APIClient(baseURLString: backendBaseURL)
                .analyzeAudio(fileURL: pendingAudioURL)
            let saved = try repository.save(response: response, duration: pendingDuration)
            latestConversation = saved
            try? FileManager.default.removeItem(at: pendingAudioURL)
            self.pendingAudioURL = nil
            pendingDuration = 0
        } catch {
            errorMessage = "Processing failed: \(error.localizedDescription)"
        }
    }
}
