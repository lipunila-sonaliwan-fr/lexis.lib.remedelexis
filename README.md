```
   _._   
 o|- -|o This project is licensed under CC BY-NC-SA 4.0 international license.
  ( l )  http://sonaliwan.fr - SIRET 13033319800013
    =    Author: jean-marc "jihem" quere 2026          
```
> L'usage commercial n'est pas couvert par cette licence, contactez **metalab (at) sonaliwan.fr**.

![](remede/distribution/lib/remede.png)

# remede : dictionnaire français et correcteur orthographique pour Lexis+

Bibliothèque Lexis+ (`lib/remede.lxb`) qui exploite la base SQLite **[Remède](https://remede.camarm.fr/)** sous licence [CECILL-2.1](https://github.com/camarm-dev/remede/blob/main/LICENSE) (`remede1.4.db`, 845 318 entrées issues du Wiktionnaire). Elle fournit :

- la **fiche** d'un mot : définitions, exemples, synonymes, antonymes, étymologie, pluriels,
  conjugaison, en table Lexis+ ou en **Markdown** prêt pour `interface.markdown` ;
- la **vérification orthographique** d'un texte : numéro et position de chaque mot inconnu, avec
  des propositions de correction, en table Lexis+, en **JSON** (format proche de LanguageTool)
  ou au format **`ispell -a` / `hunspell -a`**.

```lexis
ouvrirbase(":memoire:")                       && base DuckDB de travail (voir « Index »)
remede = paquet("remede")                     && lib/remede.lxb
remede.ouvrir("remede1.4.db")                 && premier appel : construit l'index (≈ 25 s)
? remede.fichemarkdown("maison")
pour chaque e dans remede.verifier("Il était une foi un otomobile rouje.")
  ? e.numero, e.mot, e.debut, joindre(e.suggestions, ", ")   && 6 otomobile 21 automobile, ...
suivant
? remede.verifierjson("Les enfant jouent dans la maisn.")
```

## Installation

IMPORTANT : décompresser le fichier **exemples/dicortho/remede1.4.db.7z** avant usage.

1. Copier `distribution/lib/remede.lxb` dans le dossier `lib/` du projet qui s'en sert.
2. Fournir la base `remede1.4.db`, par exemple dans le dossier du programme.
3. Le programme a besoin de DuckDB (comme tout programme Lexis+ qui utilise SQL) et de SQLite
   (paquet `sqlite`, bibliothèque du système).

Pour régénérer la bibliothèque depuis ses sources :

```
wdlexisgen remede --type=bibliotheque-lexis      → remede/distribution/lib/remede.lxb
```

## Fonctions

| Appel | Rôle |
| --- | --- |
| `ouvrir(chemin[, options]) : table` | Ouvre la base. `options` : `index` (chemin de l'index), `progression` (`@PROC(message, fraction)` pendant la construction), `reconstruire = vrai`. Renvoie `{mots, index, construit}`. |
| `fermer()` | Ferme la base et détache l'index. |
| `fiche(mot) : table?` | Fiche : `{mot, prononciation, phoneme, nature, syllabes_min, syllabes_max, elidable, feminin, definitions, synonymes, antonymes, etymologies, pluriels, conjugaisons, sources, document}`. Le mot est cherché tel quel, puis en minuscules, puis sans accents. |
| `fiches(mot) : table` | Toutes les entrées correspondantes (homographes), les plus riches d'abord. |
| `fichemarkdown(mot[, options]) : chaine` | Fiche en Markdown ; les mots cités sont des liens `mot:<mot>`. Mot inconnu : « Vouliez-vous dire… » avec des propositions. `options` : `exemples = 2`, `conjugaison = vrai`, `toutes = vrai` (homographes). |
| `existe(mot) : logique` | Vrai si le mot est dans le dictionnaire (tel quel ou en minuscules). |
| `suggestions(mot[, n = 6]) : table` | Propositions de correction, les plus probables d'abord. |
| `completer(debut[, n = 20]) : table` | Mots commençant par `debut` (accents ignorés), les plus courants d'abord. |
| `mots(texte) : table` | Découpage en mots : `{numero, mot, debut, longueur, nombre}`. |
| `verifier(texte[, options]) : table` | Mots inconnus : `{numero, mot, debut, longueur, suggestions}`. `options` : `suggestions = 5`, `ignorer = {mots}`, `majuscules = vrai` (ignore les sigles en majuscules). |
| `verifierjson(texte[, options]) : chaine` | Même résultat en JSON (voir ci-dessous). |
| `verifierispell(texte[, options]) : chaine` | Même résultat au format `ispell -a`. |
| `corriger(texte, erreur, remplacement) : chaine` | Texte avec le mot fautif (un élément de `verifier`) remplacé. |
| `version() : chaine` | Version de la bibliothèque. |

Le **numéro du mot** est son rang dans le texte (1 pour le premier mot ; les nombres comptent).
`debut` est la position du premier caractère (1 pour le début du texte, en caractères Unicode).

### JSON

Le format reprend celui de LanguageTool, qu'utilisent de nombreux éditeurs et extensions :

```json
{"software": {"name": "remede", "version": "1.0"},
 "language": {"name": "French", "code": "fr"},
 "matches": [{"message": "Faute d'orthographe possible : « maisn » ne figure pas dans le dictionnaire.",
              "shortMessage": "Faute d'orthographe",
              "offset": 26, "length": 5, "wordIndex": 6, "word": "maisn",
              "replacements": [{"value": "main"}, {"value": "maison"}, {"value": "mais"}],
              "context": {"text": "Les enfant jouent dans la maisn.", "offset": 26, "length": 5},
              "rule": {"id": "REMEDE_ORTHOGRAPHE", "issueType": "misspelling",
                       "category": {"id": "TYPOS", "name": "Faute de frappe possible"}}}]}
```

`offset` commence à 0, comme dans LanguageTool. `wordIndex` est le numéro du mot.

### ispell

Ce format est celui du protocole `ispell -a`, en mode concis. Chaque ligne du texte donne une
ligne par mot inconnu, puis une ligne vide :

```
@(#) International Ispell Version 3.2.06 (but really remede 1.0)
& otomobile 5 20: automobile, locomobile, automobiles, obombre, obombré
# xyzw 31
```

`&` signale un mot avec propositions, suivi du nombre de propositions et de la position (à
partir de 0 dans la ligne). `#` signale un mot sans proposition.

## Fonctionnement

**Mots acceptés.** Un mot est accepté s'il figure dans le dictionnaire :

- tel quel, ou en minuscules (cas d'un début de phrase) ;
- en majuscules si c'est un sigle ;
- après élision (`l'`, `d'`, `qu'`, `jusqu'`…) ;
- pour un mot composé, si chacune de ses parties est connue (`dit-il`, `va-t-en`).

Les apostrophes typographiques (’) sont acceptées.

**Propositions.** Trois sources de candidats sont combinées :

1. le même mot sans accents, pour les fautes d'accent (« ete » → été) ;
2. la distance de Damerau-Levenshtein ≤ 2, pour les fautes de frappe, lettres doublées ou
   inversées (« acceuil » → accueil, « developement » → développement) ;
3. le même son, grâce au code phonétique français double (primaire et secondaire) repris de
   `FrenchDoubleMetaphone` : « farmacie » → pharmacie, « otomobile » → automobile.

Les candidats sont classés par distance, en favorisant le même son, la même première lettre et
les mots dont la fiche est la plus riche. Cette richesse sert de fréquence approchée, car la base
ne donne pas de fréquences d'usage.

**Index.** La base SQLite n'est **jamais modifiée**. Au premier `ouvrir()`, un index DuckDB
(`remede1.4.index.duckdb`, ≈ 110 Mo) est construit à côté d'elle en 25 s environ. Il contient
les mots, leurs clés sans accents et leurs codes phonétiques. Il est ensuite attaché en lecture
seule (`remede_idx`) à la base DuckDB du programme : c'est pourquoi le programme ouvre une base,
par exemple `ouvrirbase(":memoire:")`. L'index est reconstruit si la base change de taille. Les
fiches sont lues dans la base SQLite par leur numéro de ligne.

**Durées mesurées** (machine de test à 2 cœurs) :

| Opération | Durée |
| --- | --- |
| ouverture avec l'index existant | 0,04 s |
| vérification d'un texte de 70 mots sans faute | 0,05 s |
| propositions pour un mot inconnu | 0,1 à 0,3 s (DuckDB se sert de tous les cœurs) |

## Limites

- **Orthographe lexicale seulement.** Le correcteur ne fait ni grammaire ni accords :
  « les enfant » n'est pas signalé, parce que « enfant » existe. Il ne repère pas non plus les
  homophones (« une foi » pour « une fois »).
- **Mots absents.** Les noms propres et les mots absents du Wiktionnaire sont signalés. Pour
  les ignorer, utiliser `ignorer = {...}`.
- **Données d'origine.** Les fiches sont affichées telles quelles. La colonne `syllables` de la
  base n'est pas fiable, d'où l'emploi de `min_syllables` / `max_syllables`. Quelques
  prononciations sont incomplètes (`/ete/` pour été).
- **Emplacement de l'index.** Le dossier de la base doit être accessible en écriture au premier
  lancement ; sinon, il faut donner `index = "…"` dans un dossier où l'on peut écrire.

## Exemples

- `dicortho` : application graphique avec deux onglets. « Fiche » permet de chercher un mot,
  de suivre les liens et de revenir en arrière. « Orthographe » vérifie le texte, propose des
  corrections cliquables qui remplacent le mot fautif, et affiche aussi le JSON et le format
  ispell.

![](exemples/dicortho/fiche.png)

- `diconsole` : les mêmes fonctions en console :
  `wdlexisrt diconsole/principal.prg chemin/remede1.4.db`.

### Encore une chose !
Un p'tit geste qui peut - grandement - nous aider... \[La caféïne c'est important pour une équipe de neuro-atypiques : TSA, TDAH, TAG, HPI et/ou THPI (membres de **mensa.fr** et de **triplenine.org**).\]

[![Buy Me a Coffee](buymeacoffe-fre.png)](https://buymeacoffee.com/sonaliwan.fr)
