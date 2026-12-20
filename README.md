# Skull Tally

Application iPhone (SwiftUI, iOS 17+) pour tenir les scores d'une partie de **Skull King** : paris, plis, bonus et classement, manche après manche. L'interface est en français.

> Application non officielle, faite pour un usage personnel. Elle n'est pas affiliée à l'éditeur du jeu.

<p align="center">
  <img src="docs/manche.png" alt="Écran d'une manche : paris des joueurs et classement" width="300">
  &nbsp;&nbsp;
  <img src="docs/tableau-des-scores.png" alt="Tableau des scores manche par manche" width="300">
</p>

<p align="center">
  <img src="docs/widget.jpg" alt="Widget « Qui gagne ? » en tailles moyenne et petite sur l'écran d'accueil" width="400">
  <br>
  <em>Le widget « Qui gagne ? » sur l'écran d'accueil</em>
</p>

## Fonctionnalités

- **Nouvelle partie** : saisie des joueurs (avec détection des noms en double), couleur par siège, donneur qui tourne à chaque manche.
- **Paris** : saisie protégée des paris de chaque joueur pour les 10 manches.
- **Résultats** : plis réalisés, bonus, pari du Rascal et plis perdus au Kraken, avec vérification du total de plis avant validation.
- **Tableau des scores** et **courbe des scores** au fil des manches.
- **Correction** d'une manche déjà jouée.
- **Podium** final (ex æquo gérés) et bouton revanche.
- **Historique** des parties sauvegardées.
- **Règles** du jeu résumées dans l'app : déroulement, cartes, score et bonus, accessibles depuis l'écran de nouvelle partie et le menu « … » d'une partie.
- **Widget « Qui gagne ? »** sur l'écran d'accueil, alimenté par un App Group partagé avec l'app.
- Prise en charge de VoiceOver et du texte agrandi.

## Règles de score

Règles de la nouvelle édition, implémentées dans [`Scoring.swift`](Core/Sources/SkullTallyCore/Scoring.swift) :

| Situation | Points |
| --- | --- |
| Pari réussi, pari > 0 | +20 par pli annoncé, plus les bonus |
| Pari réussi, pari = 0 | +10 × numéro de manche, plus les bonus |
| Pari raté, pari > 0 | −10 par pli d'écart (pas de bonus) |
| Pari raté, pari = 0 | −10 × numéro de manche (pas de bonus) |

Bonus, comptés seulement si le pari est réussi :

- 14 jaune, violet ou vert capturé : +10 chacun
- 14 noir capturé : +20
- Sirène capturée par un pirate : +20 chacune
- Pirate capturé par le Skull King : +30 chacun
- Skull King capturé par une sirène : +40
- Alliance (butin) où les deux joueurs réussissent leur pari : +20 chacune

Le pari du Rascal (0, 10 ou 20) est gagné si le pari est réussi et perdu sinon.

## Structure

```
Core/              Package Swift SkullTallyCore : modèle de partie, calcul des scores, classement (+ tests)
SkullTally/        App SwiftUI : écrans, sauvegarde, graphique
SkullTallyWidget/  Extension WidgetKit « Qui gagne ? »
Shared/            Code partagé entre l'app et le widget
project.yml        Description du projet pour XcodeGen
```

## Compiler

Le projet Xcode est généré par [XcodeGen](https://github.com/yonaskolb/XcodeGen) et n'est pas versionné : on modifie `project.yml`, pas le `.xcodeproj`.

```bash
brew install xcodegen
```

```bash
xcodegen
```

```bash
open SkullTally.xcodeproj
```

Le simulateur ne demande aucune configuration. Pour installer l'app sur un appareil, indique ton identifiant d'équipe Apple dans un fichier `Local.xcconfig`, ignoré par git et lu par `Signing.xcconfig` :

```bash
echo 'DEVELOPMENT_TEAM = ABCDE12345' > Local.xcconfig
```

Remplace aussi le préfixe d'identifiant (`com.alelouis`, ainsi que l'App Group `group.com.alelouis.skulltally`) dans `project.yml` par le tien, puis relance `xcodegen`.

## Tests

La logique de jeu vit dans un package Swift séparé, testable directement sur le Mac :

```bash
cd Core && swift test
```

## Licence

Distribué sous licence MIT : voir [LICENSE](LICENSE).
