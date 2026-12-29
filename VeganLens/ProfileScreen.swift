import SwiftUI

struct ProfileScreen: View {
    @AppStorage(AllergenPreferences.selectedKeysKey) private var selectedAllergenStorage = ""
    @AppStorage(AllergenPreferences.strictModeKey) private var strictMode = false
    @AppStorage(WatchlistPreferences.additivesKey) private var watchedAdditivesStorage = ""
    @AppStorage(WatchlistPreferences.ingredientKeywordsKey) private var watchedKeywordsStorage = ""
    @State private var additiveInput = ""
    @State private var keywordInput = ""

    private var selectedKeys: Set<String> {
        AllergenPreferences.decodeSelectedKeys(selectedAllergenStorage)
    }

    var body: some View {
        Form {
            allergenSection

            Section {
                Toggle(L("strict_mode_title"), isOn: $strictMode)
            } footer: {
                Text(L("strict_mode_description"))
            }

            Section {
                watchlist(
                    title: L("watchlist_keywords_title"),
                    placeholder: L("watchlist_keyword_hint"),
                    input: $keywordInput,
                    values: WatchlistPreferences.decode(watchedKeywordsStorage),
                    add: addKeyword,
                    remove: removeKeyword
                )
                watchlist(
                    title: L("watchlist_additives_title"),
                    placeholder: L("watchlist_additive_hint"),
                    input: $additiveInput,
                    values: WatchlistPreferences.decode(watchedAdditivesStorage),
                    add: addAdditive,
                    remove: removeAdditive
                )
            } header: {
                Text(L("watchlist_title"))
            } footer: {
                Text(L("watchlist_message"))
            }
        }
        .tint(Color("AccentColor"))
        .navigationTitle(L("settings_allergens_section"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var allergenSection: some View {
        let keys = selectedKeys
        let names = AllergenCatalog.options.filter { keys.contains($0.key) }.map { L($0.labelKey) }
        return Section {
            DisclosureGroup {
                ForEach(AllergenCatalog.options) { option in
                    Toggle(L(option.labelKey), isOn: Binding(
                        get: { selectedKeys.contains(option.key) },
                        set: { updateSelectedKeys(for: option.key, enabled: $0) }
                    ))
                }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    summaryRow(L("profile_manage_allergens"), count: names.count)
                    if !names.isEmpty {
                        Text(names.formatted(.list(type: .and)))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text(L("allergen_profile_title"))
        } footer: {
            Text(L("allergen_profile_message"))
        }
    }

    private func summaryRow(_ title: String, count: Int) -> some View {
        LabeledContent(title) {
            Text(count, format: .number)
                .monospacedDigit()
        }
    }

    private func watchlist(
        title: String,
        placeholder: String,
        input: Binding<String>,
        values: [String],
        add: @escaping () -> Void,
        remove: @escaping (String) -> Void
    ) -> some View {
        DisclosureGroup {
            TextField(placeholder, text: input)
                .accessibilityLabel(title)
                .accessibilityHint(placeholder)
                .onSubmit(add)
            Button(L("watchlist_add_action"), action: add)
                .disabled(input.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            if values.isEmpty {
                Text(L("watchlist_empty"))
                    .foregroundStyle(.secondary)
            }
            ForEach(values, id: \.self) { value in
                HStack {
                    Text(value)
                    Spacer()
                    Button(role: .destructive) {
                        remove(value)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(String(format: L("watchlist_remove_item"), value))
                }
            }
        } label: {
            summaryRow(title, count: values.count)
        }
    }

    private func updateSelectedKeys(for key: String, enabled: Bool) {
        var newValue = selectedKeys
        if enabled {
            newValue.insert(key)
        } else {
            newValue.remove(key)
        }
        selectedAllergenStorage = AllergenPreferences.encodeSelectedKeys(newValue)
    }

    private func addAdditive() {
        let normalized = normalizeWatchedAdditive(additiveInput)
        guard !normalized.isEmpty else { return }
        var values = WatchlistPreferences.decode(watchedAdditivesStorage)
        if !values.contains(where: { normalizeWatchedAdditive($0) == normalized }) {
            values.append(normalized)
            watchedAdditivesStorage = WatchlistPreferences.encode(values)
        }
        additiveInput = ""
    }

    private func addKeyword() {
        let trimmed = keywordInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var values = WatchlistPreferences.decode(watchedKeywordsStorage)
        if !values.contains(where: { normalizeWatchedKeyword($0) == normalizeWatchedKeyword(trimmed) }) {
            values.append(trimmed)
            watchedKeywordsStorage = WatchlistPreferences.encode(values)
        }
        keywordInput = ""
    }

    private func removeAdditive(_ value: String) {
        watchedAdditivesStorage = WatchlistPreferences.encode(
            WatchlistPreferences.decode(watchedAdditivesStorage).filter { $0 != value }
        )
    }

    private func removeKeyword(_ value: String) {
        watchedKeywordsStorage = WatchlistPreferences.encode(
            WatchlistPreferences.decode(watchedKeywordsStorage).filter { $0 != value }
        )
    }
}
