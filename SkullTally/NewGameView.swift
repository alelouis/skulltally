import SwiftUI

/// Players, in seating order, before the first round.
struct NewGameView: View {
    let onStart: ([String]) -> Void

    @State private var names: [String] = []
    @State private var draft = ""
    @FocusState private var draftFocused: Bool

    private var canStart: Bool { GameStore.playerRange.contains(names.count) }
    private var isFull: Bool { names.count >= GameStore.playerRange.upperBound }

    var body: some View {
        List {
            Section {
                ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                    HStack {
                        Text("\(index + 1)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 24)
                        Text(name)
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
                            .disabled(trimmedDraft.isEmpty)
                    }
                }
            } header: {
                Text("Joueurs, dans l'ordre de jeu")
            } footer: {
                Text("De 2 à 8 joueurs. Glissez pour supprimer, maintenez pour réordonner.")
            }

            Section {
                Button {
                    onStart(names)
                } label: {
                    Text("Commencer la partie")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canStart)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
        .navigationTitle("Nouvelle partie")
        .toolbar { EditButton().disabled(names.isEmpty) }
        .onAppear { draftFocused = true }
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespaces)
    }

    private func add() {
        guard !trimmedDraft.isEmpty, !isFull else { return }
        names.append(trimmedDraft)
        draft = ""
        draftFocused = true
    }
}

#Preview {
    NavigationStack { NewGameView { _ in } }
}
