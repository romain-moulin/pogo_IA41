# Pogo — Projet IA41 (SWI-Prolog)

Implémentation complète du jeu de stratégie combinatoire **Pogo** en **Prolog** (SWI-Prolog), réalisée dans le cadre de l'UV **IA41** (*Concepts fondamentaux en Intelligence Artificielle et langages dédiés*) à l'UTBM.

Le programme intègre l'ensemble des règles de déplacement sur piles, une intelligence artificielle reposant sur **Negamax avec élagage Alpha-Bêta**, ainsi qu'une interface console interactive avec aide intégrée.

---

## Règles du jeu

* **Matériel** : Un plateau de $3 \times 3$ cases (numérotées de `C0` à `C8`) et 12 pions (6 blancs `b` et 6 noirs `n`).
* **Position initiale** : Trois piles de 2 pions noirs sur la ligne du haut (`C0`, `C1`, `C2`) et trois piles de 2 pions blancs sur la ligne du bas (`C6`, `C7`, `C8`). Les blancs commencent.
* **Déplacements** :
  * À son tour, un joueur peut saisir **1, 2 ou 3 pièces** situées au sommet d'une même pile, à condition que la pièce tout en haut soit de sa couleur.
  * Le bloc saisi est déplacé d'un seul tenant d'un nombre de cases **strictement égal** au nombre de pièces déplacées.
  * Les déplacements se font uniquement **orthogonalement** (pas de diagonale), avec la possibilité de former un ou deux coudes pour les piles de 2 ou 3 pièces, sans jamais repasser deux fois par la même case.
  * Les cases occupées peuvent être traversées et la case d'arrivée peut déjà contenir une pile.
* **Condition de victoire** : Être le premier joueur à contrôler le sommet de **toutes les piles non vides** du plateau.

---

## Fonctionnalités

* **4 modes de jeu** :
  1. Humain (Blancs) contre Ordinateur
  2. Humain (Noirs) contre Ordinateur
  3. Ordinateur contre Ordinateur (mode démonstration)
  4. Deux joueurs humains en local
* **Intelligence Artificielle (Negamax + Alpha-Bêta)** :
  * Exploration de l'arbre de jeu avec coupures Alpha-Bêta (profondeur configurable via `profondeur_ia/1`, fixée à 4 demi-coups par défaut).
  * Déduplication des coups menant à la même case d'arrivée afin de réduire le facteur de branchement.
  * Pondération de la victoire selon la profondeur restante pour privilégier les gains rapides et retarder les défaites.
  * Fonction d'évaluation heuristique combinant le contrôle des sommets de piles et leur hauteur.
  * Mélange aléatoire des coups à score équivalent pour varier les parties.
* **Détection des parties nulles** : Arrêt automatique en cas de triple répétition d'une même position.
* **Interface console ergonomique** : Affichage des piles jouables à chaque tour, liste des coups légaux à la demande (`aide.`) et sortie propre (`q.`).

---

## Installation et lancement

### Prérequis
* **SWI-Prolog** installé sur la machine ([swi-prolog.org](https://www.swi-prolog.org/)).

### Exécution depuis un terminal
```bash
swipl ia41_pogo.pl
