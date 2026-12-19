//
//  CustomTuningView.swift
//  shamiTuner
//

import SwiftUI

/// Editor for the custom tuning: an optional name and one note per string.
/// Edits a draft; nothing is saved until OK.
struct CustomTuningView: View {
    @State private var draft: CustomTuning
    private let title: LocalizedStringKey
    private let onSave: (CustomTuning) -> Void
    @Environment(\.dismiss) private var dismiss

    init(tuning: CustomTuning, title: LocalizedStringKey = "Custom Tuning",
         onSave: @escaping (CustomTuning) -> Void) {
        _draft = State(initialValue: tuning)
        self.title = title
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name (optional)", text: $draft.name)
                        .textInputAutocapitalization(.words)
                    Toggle("Show the notes after the name", isOn: $draft.showNotesAfterName)
                }
                Section {
                    ForEach(0..<3, id: \.self) { index in
                        Picker(ShamisenString.displayName(index),
                               selection: $draft.pitchClasses[index]) {
                            ForEach(0..<12, id: \.self) { pitchClass in
                                Text(CustomTuning.pitchClassNames[pitchClass]).tag(pitchClass)
                            }
                        }
                    }
                }
                Section {
                    VStack(spacing: 6) {
                        Text(draft.matchingPreset?.japaneseName ?? String(localized: "Custom"))
                            .font(.system(size: 34, weight: .regular, design: .serif))
                            .contentTransition(.opacity)
                        if let preset = draft.matchingPreset, AppLocale.showRomaji {
                            Text(preset.romanizedName)
                                .font(.callout)
                        }
                        Text(draft.notes.map(\.nameWithOctave).joined(separator: " · "))
                            .font(.callout)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Color.ink)
                    .animation(.easeInOut(duration: 0.2), value: draft.pitchClasses)
                    .listRowBackground(Color.clear)
                } footer: {
                    Text("Ichi no ito is tuned in the usual 本 range; each higher string is the next matching note above. The key setting does not apply to a custom tuning.")
                }
            }
            .scrollContentBackground(.hidden)
            .paperBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") {
                        onSave(draft)
                        dismiss()
                    }
                }
            }
        }
    }
}

/// Saved custom tunings: add, edit, reorder and remove. Tapping a row selects it.
struct CustomTuningsView: View {
    @Bindable private var prefs = UserPreferencesManager.manager
    @Environment(\.dismiss) private var dismiss

    /// The tuning being edited in the sheet, and whether it is new.
    @State private var editing: Editing?

    private struct Editing: Identifiable {
        var tuning: CustomTuning
        var isNew: Bool
        var id: UUID { tuning.id }
    }

    var body: some View {
        NavigationStack {
            Group {
                if prefs.customTunings.isEmpty {
                    ContentUnavailableView {
                        Label("No Custom Tunings", systemImage: "tuningfork")
                    } description: {
                        Text("Add a tuning by choosing a note for each string.")
                    } actions: {
                        Button("Add Tuning") { add() }
                            .buttonStyle(.borderedProminent)
                            .tint(.ink)
                    }
                } else {
                    List {
                        Section {
                            ForEach(prefs.customTunings) { tuning in
                                row(for: tuning)
                            }
                            .onDelete { prefs.customTunings.remove(atOffsets: $0) }
                            .onMove { prefs.customTunings.move(fromOffsets: $0, toOffset: $1) }
                        } footer: {
                            Text("Tap a tuning to use it. Swipe left to edit or delete.")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .paperBackground()
            .navigationTitle("Custom Tunings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarLeading) {
                    if !prefs.customTunings.isEmpty {
                        EditButton()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Tuning", systemImage: "plus") { add() }
                }
            }
            .sheet(item: $editing) { item in
                CustomTuningView(tuning: item.tuning,
                                 title: item.isNew ? "New Tuning" : "Edit Tuning") { saved in
                    save(saved, isNew: item.isNew)
                }
            }
        }
    }

    private func row(for tuning: CustomTuning) -> some View {
        Button {
            prefs.selectCustomTuning(id: tuning.id)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tuning.displayName)
                        .foregroundStyle(Color.ink)
                    Text(subtitle(for: tuning))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if prefs.selectedCustomTuning?.id == tuning.id {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.ink)
                        .accessibilityLabel("In use")
                }
            }
            .contentShape(Rectangle())
        }
        .swipeActions(edge: .trailing) {
            Button("Delete", systemImage: "trash", role: .destructive) {
                prefs.customTunings.removeAll { $0.id == tuning.id }
            }
            .tint(.red)
            Button("Edit", systemImage: "pencil") {
                editing = Editing(tuning: tuning, isNew: false)
            }
            .tint(.ink)
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil") {
                editing = Editing(tuning: tuning, isNew: false)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                prefs.customTunings.removeAll { $0.id == tuning.id }
            }
        }
    }

    private func subtitle(for tuning: CustomTuning) -> String {
        let notes = tuning.notes.map(\.nameWithOctave).joined(separator: " · ")
        guard let preset = tuning.matchingPreset else { return notes }
        return "\(notes) — \(preset.displayName)"
    }

    private func add() {
        editing = Editing(tuning: CustomTuning(), isNew: true)
    }

    private func save(_ tuning: CustomTuning, isNew: Bool) {
        if isNew {
            prefs.customTunings.append(tuning)
            prefs.selectCustomTuning(id: tuning.id)
        } else if let index = prefs.customTunings.firstIndex(where: { $0.id == tuning.id }) {
            prefs.customTunings[index] = tuning
        }
    }
}

#Preview("Editor") {
    CustomTuningView(tuning: CustomTuning()) { _ in }
}

#Preview("List") {
    CustomTuningsView()
}
