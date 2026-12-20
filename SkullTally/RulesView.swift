import SwiftUI

/// A short reminder of the rules, to settle a question at the table without the rulebook.
/// Written in our own words; the scoring part mirrors SkullTallyCore's Scoring.swift.
struct RulesView: View {
    var body: some View {
        List {
            Section("Déroulement") {
                rule("10 manches", "À la manche n, chacun reçoit n cartes : 1 carte à la première, 10 à la dernière.")
                rule("Les paris", "Avant de jouer, tout le monde annonce en même temps le nombre de plis qu'il pense remporter. Parier 0 est permis.")
                rule("Les plis", "Le premier joueur pose une carte, les autres suivent dans le sens horaire. Le gagnant du pli ouvre le suivant.")
                rule("Fournir", "Il faut jouer la couleur demandée si on en a. Une carte spéciale peut toujours être jouée à la place.")
            }

            Section {
                rule("Couleurs", "Jaune, violet et vert, de 1 à 14 : la plus forte carte de la couleur demandée l'emporte.")
                rule("Noir (atout)", "Le noir bat les trois autres couleurs.")
                rule("Fuite", "Ne gagne jamais, sauf si le pli ne contient que des fuites : la première posée l'emporte.")
                rule("Pirate", "Bat les cartes numérotées et les sirènes.")
                rule("Skull King", "Bat les cartes numérotées et les pirates.")
                rule("Sirène", "Bat les cartes numérotées et le Skull King.")
                rule("Pirate, Skull King et sirène ensemble", "Le pirate bat la sirène, le Skull King bat le pirate, la sirène bat le Skull King. Si les trois sont dans le même pli, la sirène l'emporte.")
                rule("Tigresse", "Se joue au choix comme un pirate ou comme une fuite.")
                rule("Kraken", "Le pli est détruit : personne ne le remporte.")
                rule("Butin", "Se joue comme une fuite. Son joueur et le gagnant du pli forment une alliance.")
            } header: {
                Text("Les cartes")
            } footer: {
                Text("À cartes spéciales égales (deux pirates, deux sirènes…), la première posée l'emporte.")
            }

            Section {
                score("Pari réussi", "+20 par pli annoncé", gain: true)
                score("Pari de 0 réussi", "+10 × n° de manche", gain: true)
                score("Pari raté", "−10 par pli d'écart", gain: false)
                score("Pari de 0 raté", "−10 × n° de manche", gain: false)
            } header: {
                Text("Score")
            } footer: {
                Text("Exemple, manche 5 : pari de 2 réussi, +40 ; pari de 2 avec 4 plis, −20 ; pari de 0 raté, −50.")
            }

            Section {
                score("14 jaune, violet ou vert", "+10", gain: true)
                score("14 noir", "+20", gain: true)
                score("Sirène prise par un pirate", "+20", gain: true)
                score("Pirate pris par le Skull King", "+30", gain: true)
                score("Skull King pris par une sirène", "+40", gain: true)
                score("Alliance du butin", "+20", gain: true)
            } header: {
                Text("Bonus")
            } footer: {
                Text("Capturer une carte, c'est remporter le pli qui la contient. Les bonus ne comptent que si le pari est réussi. Pour l'alliance du butin, les deux joueurs doivent réussir leur pari.")
            }

            Section {
                rule("Pari du Rascal", "En annonçant son pari, on peut miser 0, 10 ou 20 points en plus : gagnés si le pari est réussi, perdus sinon.")
            } header: {
                Text("Variante")
            }
        }
        .navigationTitle("Règles")
    }

    private func rule(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private func score(_ title: String, _ points: String, gain: Bool) -> some View {
        // ViewThatFits: side by side when there's room, stacked with large text
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title)
                Spacer()
                Text(points).bold().foregroundStyle(gain ? Color.gain : Color.loss)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                Text(points).bold().foregroundStyle(gain ? Color.gain : Color.loss)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Toolbar button that opens the rules in a sheet.
struct RulesButton: View {
    @State private var showingRules = false

    var body: some View {
        Button("Règles", systemImage: "book") { showingRules = true }
            .sheet(isPresented: $showingRules) {
                NavigationStack {
                    RulesView()
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("OK") { showingRules = false }
                            }
                        }
                }
            }
    }
}

#Preview {
    NavigationStack { RulesView() }
}
