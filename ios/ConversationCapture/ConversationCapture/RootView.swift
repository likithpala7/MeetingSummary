import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            RecordView()
                .tabItem {
                    Label("Record", systemImage: "mic.circle.fill")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }

            DailyDigestView()
                .tabItem {
                    Label("Today", systemImage: "checklist")
                }
        }
    }
}
