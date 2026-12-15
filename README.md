# Jeu Pogo — Intelligence Artificielle (Prolog)

Implémentation complète du jeu de stratégie combinatoire **Pogo** en **Prolog** (**SWI-Prolog**), réalisée dans le cadre du cursus d'ingénieur informatique à l'UTBM (UV IA41). Le programme intègre le moteur complet des règles, une interface console interactive et une IA capable d'anticiper plusieurs coups à l'avance.

## Règles du jeu

* **Plateau et matériel :** grille de 3×3 cases (`C0` à `C8`) et 12 pions (6 blancs `b`, 6 noirs `n`). Au départ, trois piles noires `[n,n]` occupent la rangée du haut (`C0-C2`), la rangée centrale (`C3-C5`) est vide et trois piles blanches `[b,b]` occupent la rangée du bas (`C6-C8`). Les blancs commencent.

* **Contrôle des piles :** une pile appartient au joueur dont le pion se trouve tout au sommet (tête de liste en Prolog).

* **Déplacements :** à son tour, un joueur prélève 1, 2 ou 3 pions au sommet d'une pile qu'il contrôle (les pions situés juste en dessous peuvent appartenir à l'adversaire). Le bloc se déplace d'un seul tenant sur un trajet orthogonal d'une longueur strictement égale au nombre de pions déplacés, avec changements de direction à angle droit autorisés mais sans jamais repasser par une case déjà visitée (`chemin_sans_repet/4`).

* **Franchissement et empilement :** les cases occupées n'empêchent pas le passage. Les pièces déplacées viennent se poser au sommet de la pile d'arrivée, sans limite de hauteur.

* **Victoire et partie nulle :** un joueur l'emporte dès qu'il possède un pion de sa couleur au sommet de toutes les piles non vides du plateau (`victoire/2`). La partie est déclarée nulle si une même configuration se répète 3 fois (`max_repetitions(3)`).

## Intelligence Artificielle et optimisations

* **Recherche Negamax avec élagage Alpha-Bêta (`negamax/7`) :** exploration de l'arbre de jeu à une profondeur configurable (`profondeur_ia(4)` demi-coups par défaut).

* **Réduction du facteur de branchement (`coups_legaux/3`) :** déduplication des trajectoires distinctes qui partent de la même case avec le même nombre de pièces pour aboutir sur la même case d'arrivée (le plateau résultant étant identique).

* **Priorisation temporelle :** pondération des scores de victoire et de défaite par la profondeur restante (`-(1000 + Prof)`), poussant l'IA à conclure rapidement lorsqu'elle gagne et à résister le plus longtemps possible lorsqu'elle est en difficulté.

* **Fonction d'évaluation heuristique (`evaluer/3`) :** calcul du différentiel entre le joueur et son adversaire en attribuant 10 points par pile contrôlée (objectif principal du jeu) et +1 point par pion de hauteur (mesurant la mobilité potentielle).

* **Variété des parties (`meilleur_coup/3`) :** mélange aléatoire des coups légaux (`random_permutation/2`) avant le parcours pour départager naturellement les coups de même score.

## Modes de jeu et utilisation en console

Au lancement, quatre configurations sont proposées :

1. Jouer les **Blancs** contre l'IA

2. Jouer les **Noirs** contre l'IA

3. Observer une partie **IA contre IA**

4. Jouer à **deux joueurs humains** en local

### Déroulement d'un tour

Le plateau s'affiche en ASCII avec le sommet de chaque pile placé à gauche (ex. `[b,n]` signifie que le pion blanc est au-dessus du noir). Pour jouer, il suffit de saisir trois entiers successifs, **chacun suivi d'un point `.`** (syntaxe standard Prolog) :

1. La case de départ (`0.` à `8.`)

2. Le nombre de pièces à déplacer (`1.` à `3.`)

3. La case d'arrivée (`0.` à `8.`)

Le programme vérifie automatiquement la légalité du coup et reconstruit le chemin orthogonal correspondant (`afficher_coup/2`).

## Lancement du programme

### Via le terminal

```
git clone https://github.com/romain-moulin/jeu-pogo-ia-prolog.git
cd jeu-pogo-ia-prolog
swipl -s projet.pl -g main

```

### Via l'interface graphique SWI-Prolog

1. Ouvrir **SWI-Prolog**, puis charger le fichier via `File > Consult...` en sélectionnant `projet.pl`.

2. Lancer le jeu dans la console avec la requête :

   ```
   ?- main.
   
   ```

## Architecture du code (`projet.pl`)

* **Modélisation et plateau :** `plateau_initial/1`, `pile_a/3`, `remplacer_pile/4`, `voisin/2`

* **Moteur de règles :** `chemin_de_longueur/3`, `chemin_sans_repet/4`, `coup_legal/3`, `coups_legaux/3`, `appliquer_coup/3`, `victoire/2`

* **Moteur d'IA :** `evaluer/3`, `score_joueur/3`, `minimax/5`, `negamax/7`, `parcourir/10`, `meilleur_coup/3`

* **Boucle de jeu et affichage :** `main/0`, `jouer/3`, `obtenir_coup/3`, `demander_coup/2`, `afficher_plateau/1`
