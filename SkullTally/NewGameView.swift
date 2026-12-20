import SwiftData
import SwiftUI

/// Players, in seating order, before the first round. The first player deals round 1.
/// The last game's players can be taken back in one tap; the same name can't be entered twice.
struct NewGameView: View {
    let lastPlayers: [String]
    let onStart: ([String]) -> Void

    @Query(filter: #Predicate<SavedGame> { $0.isFinished }) private var finishedGames: [SavedGame]

    @State private var names: [String] = []
    @State private var draft = ""
    @FocusState private var draftFocused: Bool

    private var canStart: Bool { GameStore.playerRange.contains(names.count) }
    private var isFull: Bool { names.count >= GameStore.playerRange.upperBound }

    var body: some View {
        List {
            if names.isEmpty, GameStore.playerRange.contains(lastPlayers.count) {
                Section("Dernière partie") {
                    Button {
                        names = lastPlayers
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Reprendre les mêmes joueurs")
                                Text(lastPlayers.formatted(.list(type: .and)))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "person.3.fill")
                        }
                    }
                }
            }

            Section {
                ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                    HStack {
                        Text("\(index + 1)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 24)
                        Text(name)
                        if index == 0 {
                            Spacer()
                            Text("distribue en premier")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { names.remove(atOffsets: $0) }
                .onMove { names.move(fromOffsets: $0, toOffset: $1) }

                if !isFull {
                    HStack {
                        TextField("Nom du joueur", text: $draft)
                            .focused($draftFocused)
                            .submitLabel(.next)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .onSubmit(add)
                        Button("Ajouter", systemImage: "plus.circle.fill", action: add)
                            .labelStyle(.iconOnly)
                            .font(.title2)
                            .disabled(!canAdd)
                    }
                }
            } header: {
                Text("Joueurs, dans l'ordre de jeu")
            } footer: {
                Text("De 2 à 8 joueurs. Le premier distribue la première manche, puis la donne passe au suivant. Glissez pour supprimer, maintenez pour réordonner.")
            }
        }
        .safeAreaInset(edge: .bottom) {
            // the duplicate warning sits in the bar: it rides above the keyboard, so it's always seen
            ConfirmBar(title: "Commencer la partie", isEnabled: canStart, action: { onStart(names) }) {
                if isDuplicate {
                    Label("« \(cleanedDraft) » est déjà à la table.", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(Color.loss)
                }
            }
        }
        .navigationTitle("Nouvelle partie")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if !finishedGames.isEmpty {
                    NavigationLink {
                        HistoryView(onReplay: onStart)
                    } label: {
                        Label("Historique", systemImage: "clock.arrow.circlepath")
                    }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                RulesButton()
            }
            ToolbarItem(placement: .topBarTrailing) {
                EditButton().disabled(names.isEmpty)
            }
        }
        .onAppear { draftFocused = lastPlayers.isEmpty }
    }

    /// The draft on one line, without surrounding spaces.
    private var cleanedDraft: String {
        draft.components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    /// Same name, ignoring case and accents: « cleo » is « Cléo ».
    private var isDuplicate: Bool {
        names.contains { $0.compare(cleanedDraft, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }

    private var canAdd: Bool { !cleanedDraft.isEmpty && !isDuplicate && !isFull }

    private func add() {
        guard canAdd else { return }
        names.append(cleanedDraft)
        draft = ""
        draftFocused = true
    }
}

#Preview {
    NavigationStack { NewGameView(lastPlayers: ["Anne", "Bart", "Cléo"]) { _ in } }
}
