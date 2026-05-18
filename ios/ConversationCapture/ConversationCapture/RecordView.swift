import SwiftUI

struct RecordView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @AppStorage("backendBaseURL") private var backendBaseURL = AppConfig.defaultBackendBaseURL

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: viewModel.recorder.isRecording ? "waveform.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 74))
                        .foregroundStyle(viewModel.recorder.isRecording ? .red : .blue)

                    Text(viewModel.recorder.isRecording ? "Recording" : "Ready")
                        .font(.title2.weight(.semibold))

                    Text(formatDuration(viewModel.recorder.elapsedSeconds))
                        .font(.system(.largeTitle, design: .monospaced).weight(.medium))
                        .contentTransition(.numericText())
                }

                Text("Make sure everyone knows you are recording before you start.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button {
                    Task {
                        if viewModel.recorder.isRecording {
                            await viewModel.stopAndProcess(backendBaseURL: backendBaseURL)
                        } else {
                            await viewModel.startRecording()
                        }
                    }
                } label: {
                    Label(
                        viewModel.recorder.isRecording ? "Stop and Process" : "Start Recording",
                        systemImage: viewModel.recorder.isRecording ? "stop.fill" : "record.circle"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(viewModel.recorder.isRecording ? .red : .blue)
                .disabled(viewModel.isProcessing)

                if viewModel.isProcessing {
                    ProgressView("Processing conversation")
                        .frame(maxWidth: .infinity)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Backend")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("Backend URL", text: $backendBaseURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                }

                Spacer()

                if let errorMessage = viewModel.errorMessage {
                    VStack(spacing: 12) {
                        Text(errorMessage)
                            .font(.callout)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)

                        HStack {
                            Button("Retry") {
                                Task {
                                    await viewModel.retryProcessing(backendBaseURL: backendBaseURL)
                                }
                            }
                            .buttonStyle(.bordered)

                            Button("Discard") {
                                viewModel.discardPendingAudio()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Capture")
            .sheet(item: $viewModel.latestConversation) { summary in
                NavigationStack {
                    ConversationDetailView(summary: summary)
                }
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds.rounded(.down))
        return String(format: "%02d:%02d", totalSeconds / 60, totalSeconds % 60)
    }
}
