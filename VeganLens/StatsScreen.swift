import SwiftUI
import SwiftData

struct StatsScreen: View {
    @Query private var records: [ScanRecord]
    @Query private var favorites: [FavoriteProduct]
    @Query private var shoppingItems: [ShoppingListItem]
    @AppStorage(B12ReminderSettings.enabledKey) private var b12Enabled = false
    @State private var b12TakenDays = B12TakenStore.days()

    private var showB12: Bool { b12Enabled || !b12TakenDays.isEmpty }

    private var stats: ScanStats {
        computeScanStats(
            records.map { ScanStatsInput(verdict: $0.verdict, category: $0.category, timestamp: $0.timestamp) },
            now: Date()
        )
    }

    var body: some View {
        Group {
            if records.isEmpty && !showB12 {
                ContentUnavailableView(
                    L("stats_empty_title"),
                    systemImage: "chart.bar",
                    description: Text(L("stats_empty_message"))
                )
            } else {
                content
            }
        }
        .onAppear { b12TakenDays = B12TakenStore.days() }
        .navigationTitle(L("stats_title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var content: some View {
        List {
            if showB12 {
                b12Section
            }
            if records.isEmpty {
                Section {
                    Text(L("stats_empty_message"))
                        .appFont(.body)
                        .foregroundStyle(.secondary)
                }
            } else {
                scanSections(stats)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var b12Section: some View {
        let now = Date()
        let streak = computeB12Streak(
            takenDays: b12TakenDays,
            weekdays: B12ReminderSettings.storedWeekdays(),
            now: now,
            calendar: .current
        )
        let takenToday = b12TakenDays.contains(b12DayKey(now, calendar: .current))
        return Section {
            statRow(L("b12_streak_current"), streak.current)
            statRow(L("b12_streak_best"), streak.best)
            if takenToday {
                Label(L("b12_taken_today_done"), systemImage: "checkmark.circle.fill")
                    .appFont(.body, weight: .semibold)
                    .foregroundStyle(.green)
            } else {
                Button {
                    b12TakenDays = B12TakenStore.markTakenToday()
                    Task {
                        b12TakenDays = await B12ReminderScheduler.markTakenToday()
                    }
                } label: {
                    Label(L("b12_taken_today_button"), systemImage: "pills.fill")
                        .appFont(.body, weight: .semibold)
                }
            }
        } header: {
            Text(L("b12_streak_title"))
        } footer: {
            Text(L("b12_streak_note"))
        }
    }

    @ViewBuilder
    private func scanSections(_ stats: ScanStats) -> some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(stats.total)")
                        .appFont(.largeTitle, weight: .bold)
                    Text(L("stats_total_scans"))
                        .appFont(.headline)
                }
                .accessibilityElement(children: .combine)
                statRow(L("stats_last_30_days"), stats.lastThirtyDays)
                if let percent = stats.veganPercent {
                    Text(LF("stats_vegan_share", percent))
                        .appFont(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Section(L("stats_verdicts_title")) {
                ForEach([VeganStatus.vegan, .maybe, .notVegan, .unknown], id: \.self) { status in
                    HStack {
                        VerdictChip(status: status)
                        Spacer()
                        Text("\(verdictCount(status, in: stats))")
                            .appFont(.body, weight: .semibold)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            if !stats.topCategories.isEmpty {
                Section(L("stats_top_categories")) {
                    ForEach(stats.topCategories, id: \.category) { entry in
                        statRow(entry.category.localizedName, entry.count)
                    }
                }
            }

            Section {
                statRow(L("stats_favorites"), favorites.count)
                statRow(L("stats_shopping_list"), shoppingItems.filter { !$0.checked }.count)
            } footer: {
                Text(L("stats_local_note"))
            }
    }

    private func verdictCount(_ status: VeganStatus, in stats: ScanStats) -> Int {
        switch status {
        case .vegan: return stats.vegan
        case .notVegan: return stats.notVegan
        case .maybe: return stats.maybe
        case .unknown: return stats.unknown
        }
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        HStack {
            Text(label)
                .appFont(.body)
            Spacer()
            Text("\(value)")
                .appFont(.body, weight: .semibold)
        }
        .accessibilityElement(children: .combine)
    }
}
