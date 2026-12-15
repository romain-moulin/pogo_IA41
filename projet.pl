% ==================================================================
%                    POGO  -  Projet IA41 (SWI-Prolog)
% ==================================================================
% Lancement :   swipl projet.pl     puis     ?- main.
%
% Convention : une pile est une liste dont la TETE est le SOMMET.
%              b = pion blanc, n = pion noir.
%              Les cases sont numerotees 0..8 (ligne par ligne) :
%                    0 1 2
%                    3 4 5
%                    6 7 8
% ==================================================================

:- encoding(utf8).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(random)).

:- dynamic type_joueur/2.

% Profondeur de recherche de l'IA (en demi-coups). 4 = bon compromis.
% Si c'est trop lent, passer a 3 ; pour une IA plus forte, essayer 5.
profondeur_ia(4).

% Nombre de fois qu'une meme position peut apparaitre avant de declarer nul
max_repetitions(3).

% ==================================================================
%                       CONFIGURATION DU JEU
% ==================================================================

% Piles de 2 pions : noirs sur C0, C1, C2 ; blancs sur C6, C7, C8.
plateau_initial([
    [n,n],[n,n],[n,n],
    [],[],[],
    [b,b],[b,b],[b,b]
]).

nom_couleur(b, blanc).
nom_couleur(n, noir).

%-------------------------------------------------------------%
%     pile_a(Plateau, Index, Pile)
%-------------------------------------------------------------%
pile_a([Pile|_], 0, Pile).
pile_a([_|R], I, P) :- I > 0, I1 is I - 1, pile_a(R, I1, P).

%-------------------------------------------------------------%
%     remplacer_pile(Plateau, Index, NouvellePile, NouveauPlateau)
%-------------------------------------------------------------%
remplacer_pile([_|R], 0, NP, [NP|R]).
remplacer_pile([T|R1], Index, NPile, [T|R2]) :-
    Index > 0,
    I1 is Index - 1,
    remplacer_pile(R1, I1, NPile, R2).

%-------------------------------------------------------------%
%     voisin(Index, VoisinIndex)  (connexions orthogonales)
%-------------------------------------------------------------%
voisin(0, 1). voisin(0, 3).
voisin(1, 0). voisin(1, 2). voisin(1, 4).
voisin(2, 1). voisin(2, 5).
voisin(3, 0). voisin(3, 4). voisin(3, 6).
voisin(4, 1). voisin(4, 3). voisin(4, 5). voisin(4, 7).
voisin(5, 2). voisin(5, 4). voisin(5, 8).
voisin(6, 3). voisin(6, 7).
voisin(7, 4). voisin(7, 6). voisin(7, 8).
voisin(8, 5). voisin(8, 7).

% ==================================================================
%                       LOGIQUE DES DEPLACEMENTS
% ==================================================================

%-------------------------------------------------------------%
%     chemin_de_longueur(+Depart, +Pas, ?Chemin)
%  Chemin = [Depart, ..., Arrivee] : Pas deplacements orthogonaux,
%  sans jamais repasser par une case deja visitee.
%  Fonctionne en generation ET en verification.
%-------------------------------------------------------------%
chemin_de_longueur(Depart, Pas, [Depart|R]) :-
    integer(Pas),
    Pas >= 1,
    chemin_sans_repet(Depart, Pas, [Depart], R).

chemin_sans_repet(_, 0, _, []).
chemin_sans_repet(Actuel, Pas, Visitees, [Next|R]) :-
    Pas > 0,
    voisin(Actuel, Next),
    \+ member(Next, Visitees),
    P1 is Pas - 1,
    chemin_sans_repet(Next, P1, [Next|Visitees], R).

%-------------------------------------------------------------%
%     pieces_deplacables(+Pile, -Max)
%  On peut deplacer jusqu'a 3 pieces, quelles que soient leurs
%  couleurs (seul le SOMMET doit etre au joueur).
%-------------------------------------------------------------%
pieces_deplacables(Pile, Max) :-
    length(Pile, L),
    Max is min(L, 3).

%-------------------------------------------------------------%
%     coup_legal(+Plateau, +Joueur, +Coup)
%  Coup = coup(CaseDepart, NbPieces, Chemin)
%-------------------------------------------------------------%
coup_legal(Plateau, Joueur, coup(Depart, N, Chemin)) :-
    integer(Depart), between(0, 8, Depart),
    integer(N), N >= 1, N =< 3,
    pile_a(Plateau, Depart, Pile),
    Pile = [Joueur|_],                    % le sommet appartient au joueur
    pieces_deplacables(Pile, Max),
    N =< Max,                             % assez de pieces dans la pile
    is_list(Chemin),
    chemin_de_longueur(Depart, N, Chemin),!.

%-------------------------------------------------------------%
%     coups_legaux(+Plateau, +Joueur, -Coups)
%  Tous les coups (1, 2 ou 3 pieces). Deux chemins differents qui
%  menent a la meme arrivee donnent le meme plateau : on n'en garde
%  qu'un pour ne pas explorer deux fois la meme position.
%-------------------------------------------------------------%
coups_legaux(Plateau, Joueur, Coups) :-
    findall(D-N-A-coup(D, N, Chemin),
            (   between(0, 8, D),
                pile_a(Plateau, D, Pile),
                Pile = [Joueur|_],
                pieces_deplacables(Pile, Max),
                between(1, Max, N),
                chemin_de_longueur(D, N, Chemin),
                last(Chemin, A)
            ),
            Paires),
    sort(1, @<, Paires, Uniques),
    pairs_values(Uniques, Coups).

% ==================================================================
%                       APPLICATION DU COUP
% ==================================================================

%-------------------------------------------------------------%
%     prendre_pieces(Pile, Nombre, PiecesPrises, Reste)
%-------------------------------------------------------------%
prendre_pieces(Pile, 0, [], Pile).
prendre_pieces([T|R], N, [T|R2], Reste) :-
    N > 0,
    N1 is N - 1,
    prendre_pieces(R, N1, R2, Reste).

%-------------------------------------------------------------%
%     deposer_pieces(PileDestination, PiecesPrises, NouvellePile)
%  Le bloc se deplace d'un seul tenant : l'ordre est conserve.
%-------------------------------------------------------------%
deposer_pieces(PileDestination, PiecesPrises, NouvellePile) :-
    append(PiecesPrises, PileDestination, NouvellePile).

%-------------------------------------------------------------%
%     appliquer_coup(Plateau, Coup, NouveauPlateau)
%-------------------------------------------------------------%
appliquer_coup(Plateau, coup(Depart, NbPieces, Chemin), NouveauPlateau) :-
    pile_a(Plateau, Depart, PileDepart),
    last(Chemin, Arrivee),
    pile_a(Plateau, Arrivee, PileArrivee),
    prendre_pieces(PileDepart, NbPieces, PiecesPrises, ResteDepart),
    deposer_pieces(PileArrivee, PiecesPrises, NouvellePileArrivee),
    remplacer_pile(Plateau, Depart, ResteDepart, PlateauIntermediaire),
    remplacer_pile(PlateauIntermediaire, Arrivee, NouvellePileArrivee, NouveauPlateau).

% ==================================================================
%                           VICTOIRE
% ==================================================================

%-------------------------------------------------------------%
%     victoire(Plateau, Joueur)
%  Toutes les piles non vides ont un pion du joueur au sommet.
%-------------------------------------------------------------%
victoire(Plateau, Joueur) :-
    verif_victoire(Plateau, Joueur).

verif_victoire([], _).
verif_victoire([[]|R], Joueur) :-
    verif_victoire(R, Joueur).
verif_victoire([[Joueur|_]|R], Joueur) :-
    verif_victoire(R, Joueur).

% ==================================================================
%                       INTELLIGENCE ARTIFICIELLE
% ==================================================================

%-------------------------------------------------------------%
%     evaluer(Plateau, Joueur, Score)
%  Point de vue de Joueur : score(Joueur) - score(Adversaire).
%-------------------------------------------------------------%
evaluer(Plateau, Joueur, Score) :-
    changer_joueur(Joueur, Adversaire),
    score_joueur(Plateau, Joueur, SJ),
    score_joueur(Plateau, Adversaire, SA),
    Score is SJ - SA.

% Chaque pile dominee vaut 10 points (c'est le but du jeu : les dominer
% toutes) + 1 point par pion de hauteur (grosse pile = plus mobile).
score_joueur(Plateau, Joueur, Score) :-
    findall(V,
            (   member(Pile, Plateau),
                Pile = [Joueur|_],
                length(Pile, H),
                V is 10 + H
            ),
            Valeurs),
    sum_list(Valeurs, Score).

%-------------------------------------------------------------%
%     minimax(Plateau, Joueur, Profondeur, MeilleurCoup, Score)
%  Version negamax avec elagage alpha-beta.
%-------------------------------------------------------------%
minimax(Plateau, Joueur, Profondeur, MeilleurCoup, Score) :-
    negamax(Plateau, Joueur, Profondeur, -100000, 100000, MeilleurCoup, Score).

% Cas 1 : l'adversaire (qui vient de jouer) a gagne -> defaite pour Joueur.
%         Plus la defaite est proche (Prof restante grande), pire c'est.
negamax(Plateau, Joueur, Prof, _, _, none, Score) :-
    changer_joueur(Joueur, Adversaire),
    victoire(Plateau, Adversaire),
    !,
    Score is -(1000 + Prof).
% Cas 2 : feuille -> heuristique.
negamax(Plateau, Joueur, 0, _, _, none, Score) :-
    !,
    evaluer(Plateau, Joueur, Score).
% Cas 3 : on developpe les coups.
negamax(Plateau, Joueur, Prof, Alpha, Beta, Coup, Score) :-
    coups_legaux(Plateau, Joueur, Coups),
    (   Coups = []
    ->  Coup = none, Score = -1000
    ;   P1 is Prof - 1,
        parcourir(Coups, Plateau, Joueur, P1, Alpha, Beta, none, -100000, Coup, Score)
    ).

%-------------------------------------------------------------%
%  parcourir(+Coups, +Plateau, +Joueur, +Prof, +Alpha, +Beta,
%            +MeilleurActuel, +ScoreActuel, -MeilleurCoup, -MeilleurScore)
%-------------------------------------------------------------%
parcourir([], _, _, _, _, _, Meilleur, ScoreMax, Meilleur, ScoreMax).
parcourir([Coup|R], Plateau, Joueur, Prof, Alpha, Beta, Meilleur0, Score0, Meilleur, Score) :-
    appliquer_coup(Plateau, Coup, Nouveau),
    changer_joueur(Joueur, Adversaire),
    NegBeta is -Beta,
    NegAlpha is -Alpha,
    negamax(Nouveau, Adversaire, Prof, NegBeta, NegAlpha, _, ScoreAdv),
    ScoreCoup is -ScoreAdv,
    (   ScoreCoup > Score0
    ->  Meilleur1 = Coup, Score1 = ScoreCoup
    ;   Meilleur1 = Meilleur0, Score1 = Score0
    ),
    Alpha1 is max(Alpha, Score1),
    (   Alpha1 >= Beta
    ->  Meilleur = Meilleur1, Score = Score1          % coupure beta
    ;   parcourir(R, Plateau, Joueur, Prof, Alpha1, Beta, Meilleur1, Score1, Meilleur, Score)
    ).

%-------------------------------------------------------------%
%     meilleur_coup(Plateau, Joueur, Coup)
%  Les coups sont melanges avant la recherche : a score egal,
%  l'IA ne joue pas toujours le meme coup (parties plus variees).
%-------------------------------------------------------------%
meilleur_coup(Plateau, Joueur, Coup) :-
    profondeur_ia(Prof),
    coups_legaux(Plateau, Joueur, Coups0),
    Coups0 \= [],
    random_permutation(Coups0, Coups),
    P1 is Prof - 1,
    parcourir(Coups, Plateau, Joueur, P1, -100000, 100000, none, -100000, Coup, _).

% ==================================================================
%                       BOUCLE DE JEU
% ==================================================================

changer_joueur(n, b).
changer_joueur(b, n).

changer_joueur_joueur(joueur(_, C1), joueur(Type2, C2)) :-
    changer_joueur(C1, C2),
    type_joueur(C2, Type2).

%-------------------------------------------------------------%
%     jouer(Plateau, Joueur)      Joueur = joueur(Type, Couleur)
%  jouer/3 garde l'historique des positions pour detecter les nulles.
%-------------------------------------------------------------%
jouer(Plateau, Joueur) :-
    jouer(Plateau, Joueur, []).

% Clause 1 : le joueur precedent a gagne.
jouer(Plateau, joueur(_, Couleur), _) :-
    changer_joueur(Couleur, Precedent),
    victoire(Plateau, Precedent),
    !,
    afficher_plateau(Plateau),
    nom_couleur(Precedent, Nom),
    format('~n=== PARTIE TERMINEE ! Le joueur ~w (~w) a gagne ! ===~n', [Nom, Precedent]).

% Clause 2 : partie nulle (meme position trop souvent repetee).
jouer(Plateau, joueur(_, Couleur), Historique) :-
    Etat = Plateau-Couleur,
    include(==(Etat), Historique, Occurrences),
    length(Occurrences, N),
    max_repetitions(Max),
    N >= Max - 1,
    !,
    afficher_plateau(Plateau),
    format('~n=== PARTIE NULLE : position repetee ~w fois ===~n', [Max]).

% Clause 3 : un tour normal.
jouer(Plateau, joueur(Type, Couleur), Historique) :-
    afficher_plateau(Plateau),
    nom_couleur(Couleur, Nom),
    format('--- Au tour du joueur ~w (~w) ---~n', [Nom, Couleur]),
    obtenir_coup(Plateau, joueur(Type, Couleur), Coup),
    afficher_coup(Couleur, Coup),
    appliquer_coup(Plateau, Coup, NouveauPlateau),
    changer_joueur_joueur(joueur(Type, Couleur), Suivant),
    jouer(NouveauPlateau, Suivant, [Plateau-Couleur|Historique]).

%-------------------------------------------------------------%
%     obtenir_coup(Plateau, Joueur, Coup)
%-------------------------------------------------------------%
obtenir_coup(Plateau, joueur(human, Couleur), Coup) :-
    repeat,
        demander_coup(Couleur, Essai),
        (   coup_legal(Plateau, Couleur, Essai)
        ->  Coup = Essai, !
        ;   writeln('Coup illegal : le sommet de la pile doit etre a vous, la pile doit contenir assez'),
            writeln('de pieces, et l''arrivee doit etre a exactement N pas orthogonaux (sans repasser'),
            writeln('par une meme case). Reessayez.'),
            fail
        ).
obtenir_coup(Plateau, joueur(ai, Couleur), Coup) :-
    format('L''IA (~w) reflechit...~n', [Couleur]),
    meilleur_coup(Plateau, Couleur, Coup),
    sleep(0.5).

% ==================================================================
%                       INTERFACE TEXTUELLE
% ==================================================================

%-------------------------------------------------------------%
%     demander_coup(Couleur, Coup)
%  Le joueur donne : case de depart, nombre de pieces, case d'arrivee.
%  Le chemin est retrouve automatiquement.
%-------------------------------------------------------------%
demander_coup(Couleur, Coup) :-
    nom_couleur(Couleur, Nom),
    format('~n--- Saisie du coup (joueur ~w) --- (chaque reponse se termine par un point)~n', [Nom]),
    lire_entier('Case de depart (0-8) : ', 0, 8, D),
    lire_entier('Nombre de pieces a deplacer (1-3) : ', 1, 3, N),
    lire_entier('Case d''arrivee (0-8) : ', 0, 8, A),
    (   chemin_de_longueur(D, N, Chemin), last(Chemin, A)
    ->  Coup = coup(D, N, Chemin)
    ;   Coup = coup(D, N, [])          % aucun chemin : sera refuse par coup_legal
    ).

lire_entier(Invite, Min, Max, Valeur) :-
    repeat,
        format('~w', [Invite]), flush_output,
        catch(read(T), _, T = erreur),
        (   T == end_of_file
        ->  nl, writeln('Fin de saisie, arret de la partie.'), halt
        ;   integer(T), T >= Min, T =< Max
        ->  Valeur = T, !
        ;   format('Entrez un entier entre ~w et ~w, suivi d''un point.~n', [Min, Max]),
            fail
        ).

afficher_coup(Couleur, coup(Depart, Nb, Chemin)) :-
    nom_couleur(Couleur, Nom),
    last(Chemin, Arrivee),
    atomic_list_concat(Chemin, ' -> ', Texte),
    format('  >> Le joueur ~w deplace ~w piece(s) de C~w vers C~w (chemin : ~w).~n',
           [Nom, Nb, Depart, Arrivee, Texte]).

%-------------------------------------------------------------%
%     afficher_plateau(Plateau)
%-------------------------------------------------------------%
afficher_plateau(Plateau) :-
    Plateau = [P0, P1, P2, P3, P4, P5, P6, P7, P8],
    nl,
    writeln('  (b = blanc, n = noir ; le SOMMET de chaque pile est a gauche)'),
    afficher_rangee(0, [P0, P1, P2]),
    afficher_rangee(3, [P3, P4, P5]),
    afficher_rangee(6, [P6, P7, P8]),
    writeln('  +---------------+---------------+---------------+'),
    nl.

afficher_rangee(Debut, Piles) :-
    writeln('  +---------------+---------------+---------------+'),
    write('  |'),
    forall(between(0, 2, K),
           (   I is Debut + K,
               format(atom(T), 'C~w', [I]),
               ecrire_centre(T),
               write('|')
           )),
    nl,
    write('  |'),
    forall(member(P, Piles),
           (   texte_pile(P, T2),
               ecrire_centre(T2),
               write('|')
           )),
    nl.

texte_pile([], vide) :- !.
texte_pile(Pile, Texte) :-
    atomic_list_concat(Pile, ',', Long),
    (   atom_length(Long, L), L > 15
    ->  sub_atom(Long, 0, 12, _, Court),
        atom_concat(Court, '...', Texte)
    ;   Texte = Long
    ).

ecrire_centre(Texte) :-
    atom_length(Texte, L),
    Gauche is max(0, (15 - L) // 2),
    Droite is max(0, 15 - L - Gauche),
    tab(Gauche), write(Texte), tab(Droite).

% ==================================================================
%                       LANCEMENT DU JEU
% ==================================================================

% mode_jeu(Choix, TypeBlanc, TypeNoir)
mode_jeu(1, human, ai).
mode_jeu(2, ai, human).
mode_jeu(3, ai, ai).
mode_jeu(4, human, human).

choisir_mode(TypeB, TypeN) :-
    writeln(''),
    writeln('Que voulez-vous faire ?'),
    writeln('  1. Jouer les BLANCS contre l''ordinateur'),
    writeln('  2. Jouer les NOIRS contre l''ordinateur'),
    writeln('  3. Regarder l''ordinateur jouer contre lui-meme'),
    writeln('  4. Deux joueurs humains'),
    lire_entier('Votre choix (1-4) : ', 1, 4, Choix),
    mode_jeu(Choix, TypeB, TypeN).

main :-
    writeln('----------------------------------------------'),
    writeln('         Lancement du jeu POGO en Prolog      '),
    writeln('----------------------------------------------'),
    choisir_mode(TypeB, TypeN),
    retractall(type_joueur(_, _)),
    assertz(type_joueur(b, TypeB)),
    assertz(type_joueur(n, TypeN)),
    plateau_initial(Plateau),
    writeln('Les BLANCS commencent.'),
    jouer(Plateau, joueur(TypeB, b)).