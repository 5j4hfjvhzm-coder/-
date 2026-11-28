import Charts
import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: Store

    private var recent: [Session] { Array(store.sessions.suffix(30)) }

    var body: some View {
        NavigationStack {
            List {
                if store.sessions.isEmpty {
                    ContentUnavailableView(
                        "아직 기록이 없어요",
                        systemImage: "chart.line.uptrend.xyaxis",
                        description: Text("연습 탭에서 글을 하나 골라 읽어 보세요.")
                    )
                } else {
                    Section {
                        HStack(spacing: 12) {
                            StatTile(title: "최근 평균", value: store.recentAverageWPM.map { "\($0)" } ?? "–", unit: "WPM")
                            StatTile(title: "최고", value: store.bestWPM.map { "\($0)" } ?? "–", unit: "WPM")
                            StatTile(
                                title: "이해도",
                                value: store.averageComprehension.map { "\(Int(($0 * 100).rounded()))%" } ?? "–",
                                unit: "최근 평균"
                            )
                        }
                        HStack(spacing: 12) {
                            StatTile(title: "연습 횟수", value: "\(store.sessions.count)", unit: "번")
                            StatTile(title: "오늘", value: "\(store.todayCount)", unit: "번")
                            StatTile(title: "연속", value: "\(store.streak)", unit: "일 🔥")
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)

                    Section("속도 변화 (최근 \(recent.count)번)") {
                        chart
                            .frame(height: 220)
                            .padding(.vertical, 8)
                    }

                    Section("전체 기록") {
                        ForEach(store.sessions.reversed()) { s in
                            SessionRow(session: s)
                        }
                        .onDelete { offsets in
                            let list = Array(store.sessions.reversed())
                            store.deleteSessions(ids: Set(offsets.map { list[$0].id }))
                        }
                    }
                }
            }
            .navigationTitle("기록")
        }
    }

    private var chart: some View {
        Chart {
            ForEach(Array(recent.enumerated()), id: \.element.id) { i, s in
                LineMark(x: .value("회차", i + 1), y: .value("WPM", s.wpm))
                    .foregroundStyle(by: .value("종류", "읽기 속도"))
                PointMark(x: .value("회차", i + 1), y: .value("WPM", s.wpm))
                    .foregroundStyle(by: .value("종류", "읽기 속도"))
                if s.comprehension != nil {
                    LineMark(x: .value("회차", i + 1), y: .value("WPM", s.effectiveWPM))
                        .foregroundStyle(by: .value("종류", "유효 속도"))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
            }
        }
        .chartForegroundStyleScale([
            "읽기 속도": Color.accentColor,
            "유효 속도": Color.green,
        ])
        .chartXAxisLabel("회차")
        .chartYAxisLabel("WPM")
    }
}
