import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem { Label("연습", systemImage: "book") }
            StatsView()
                .tabItem { Label("기록", systemImage: "chart.line.uptrend.xyaxis") }
            SettingsView()
                .tabItem { Label("설정", systemImage: "gearshape") }
        }
    }
}

#Preview {
    ContentView().environmentObject(Store())
}
