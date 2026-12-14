---
layout: post
title: "Utiliser les données Remède"
date: 2023-11-19
readable_date: 19 Novembre 2023
cover: /assets/blog_useremede.png
author: Armand, maintainer of Remède
tags: 
  - Documentation
---

Ce poste est destiné à vous apprendre comment intégrer notre dictionnaire dans vos applications...

## Table des matières

- [Pourquoi utiliser Remède ?](#pourquoi-utiliser-remède-)
- [Utilisation de nos services](#utiliser-nos-services)
  - [Avec l'API](#avec-lapi)
    - [Déployer votre propre instance](#lancez-votre-propre-instance)
  - [Avec nos fichiers JSON](#avec-les-fichiers-json)
  - [Avec notre base Sqlite](#avec-la-base-sqlite)
- [Attributions](#attributions)

## Pourquoi utiliser Remède ?

Si vous avez besoins de chercher une définition, des synonymes, des antonymes et plus d'informations à propos d'un mot Remède est fait pour vous:
- 100% open source
- Français
- Tout type de support (JSON, API, Sqlite)
- +220 000 mots 

## Utiliser nos services

Vous avez désormais trouvé l'outil parfait pour s'intégrer dans votre projet.
Vous verrez ci-dessous comment procéder pour chaque support disponible...

Chaque support renvoie un document JSON suivant le [schéma REMEDE](/FR#schéma-de-document-remède)

### Avec l'API

Remède possède sa propre API écrite en python avec Fastapi.

Une instance publique est accessible à [api-remede.camarm.fr](https://api-remede.camarm.fr) (retrouvez la documentation [ici](https://api-remede.camarm.fr/docs)).

Elle vous permet de:

- Rechercher un mot (renvoie 6 mots commençant par `query `): `/autocomplete/[query]`
- Obtenir le document d'un mot: `/word/[word]`
- Obtenir un mot aléatoire: `/random`
- Télécharger la base Sqlite: `/download`
- Obtenir des informations sur l'API: `/`

Cette option est conseillée pour les applications **web**, **basées sur le web**, **light**.

#### Lancez votre propre instance

Il est possible que vous vouliez garder le contrôle et la maintenance de votre propre API. C'est pour cela que vous pouvez facilement lancer votre propre instance.
1. Clonez [le dépôt](https://github.com/camarm-dev/remede)
2. Suivez la documentation [configurer et lancer l'api](/FR#api)


### Avec les fichiers JSON

Remède stocke par défaut ses mots indexés dans des fichiers JSON.


Ils sont disponibles depuis la racine du projet dans le dossier [data](https://github.com/camarm-dev/remede/tree/main/data), sous les noms [REMEDE_[lettre].json](https://github.com/camarm-dev/remede/tree/main/data).
Le ficher [REMEDE_a.json](https://github.com/camarm-dev/remede/tree/main/data/REMEDE_a.json) contient tous les mots commençants par 'a' et ainsi de suite...


Ils contiennent chaque mot, représentés par une clé du dictionnaire, qui est associée au document Remède de ce mot.

Cette option est conseillée pour les applications **javascript**, **python**, **expérimentales**.

- [Télécharger](/assets/REMEDE_json.zip)

### Avec la base Sqlite

Une base Sqlite peut être générée depuis les données JSON avec le script `generate_sqlite.py`, placé à la racine du projet.

Elle est formée ainsi:
- Une table dictionary
- Avec les champs
  - `word`: le mot
  - `document`: le document associé, en format JSON

Cette option est conseillée pour les applications **backend**, **utilitaire**, **natives**.

- <a href="https://api-remede.camarm.fr/download" download="remede.db">Télécharger</a>

## Attributions

Merci de préciser que vous utilisez nos services dans vos applications:
- Nom et url du repo
- eg: par Remède <https://github.com/camarm-dev/remede>

Licence [Cecill V2.1](https://github.com/camarm-dev/remede/blob/main/LICENSE)

# Database

Remède brings its own database. It is built from various sources which makes it huge ! Learn more about it in this section.&#x20;

# Database schema

Remède database is an **Sqlite 3** database.

## Tables

The database only has two tables :

| Name       | Description                                                                                    |
| ---------- | ---------------------------------------------------------------------------------------------- |
| dictionary | all Remède [documents](https://docs.remede.camarm.fr/docs/database/schema)                     |
| sources    | Remède sources links (to make the database lighter, we only store sources' ids, not full link) |

## Dictionary table

The `dictionary` table of Remède contains the following fields:

| Field          | Description                                                                               | Type      | Example                                       |
| -------------- | ----------------------------------------------------------------------------------------- | --------- | --------------------------------------------- |
| word           | The word                                                                                  | `string`  | `manger`                                      |
| indexed        | The word but case, accent and special chars insensitive                                   | `string`  | `manger` (`a vue d oeil` is a better example) |
| phoneme        | The word's phoneme                                                                        | `string`  | `m#Ze`                                        |
| nature         | The word's nature                                                                         | `string`  | `VER\|manger`                                 |
| syllables      | The word's syllables number                                                               | `integer` | `2`                                           |
| min\_syllables | The word's max syllables number^2                                                         | `integer` | `2`                                           |
| max\_syllables | The word's min syllables number^2                                                         | `integer` | `3`                                           |
| elidable       | Can the word be precede by an "élide"^1                                                   | `boolean` | `false` or `null` if no data                  |
| feminine       | Is the last phoneme "féminine"                                                            | `boolean` | `false` or `null` if no data                  |
| document       | The word's [document](https://docs.remede.camarm.fr/docs/database/schema), as JSON-string | `string`  | `{...}`                                       |

* See [Rimes](https://docs.remede.camarm.fr/docs/database/rimes) to know how this is used as a rhymes dictionary

## Sources table

The `sources` table of Remède contains the following fields:

| Field      | Description                                           | Type     | Example                                    |
| ---------- | ----------------------------------------------------- | -------- | ------------------------------------------ |
| identifier | The source id                                         | `string` | `fr_wik`                                   |
| label      | The source label, or the translation path             | `string` | `Wiktionnaire` or `definition.conjugation` |
| url        | The source's url. {word} will be replaced by the word | `string` | `https://fr.wiktionary.org/wiki/{word}`    |

***

# Document schema

[Download Remède Document JSON Schema](https://github.com/camarm-dev/remede/tree/main/data/remede.schema.json)

Or use it into your JSON files:

```json
{
  "$schema": "https://remede.camarm.fr/schema.json"
}
```

JSON schema of an indexed word by Remède looks like:

```json
{
  "synonyms": [
    "acupuncture",
    ...
  ],
  "antonyms": [
    "embrocation",
    ...
  ],
  "etymologies": [
    "Du latin <i>remĕdium</i>."
  ],
  "definitions": [
    {
      "gender": "masculin",
      "nature": "Nom propre",
      "explanations": [
        "(Informatique) Dictionnaire français, open source et gratuit qui a pour objectif de remplacer Antidote."
      ],
      "examples": [
        {
          "content": "Tu connais pas <b>Remède</b> ? C'est le meilleur dictionnaire mobile !",
          "sources": "Un utilisateur de Remède, 2024"
        }
      ],
      "plurals": []
    },
    {
      "gender": "masculin",
      "nature": "Nom commun",
      "explanations": [
        "(Médecine) Substance qui sert à guérir un mal ou une maladie. ",
        "(Sens figuré) Ce qui sert à guérir les maladies de l’âme. ",
        "(Sens figuré) Ce qui sert à prévenir, surmonter ou faire cesser un malheur, un inconvénient ou une disgrâce. ",
        "(En particulier) Lavement. "
      ],
      "examples": [
        {
          "content": "<i>Le suc d'une certaine plante appelée par les Caraïbes </i>touloula<i>, et par les Français </i>herbes aux flèches<i>, est, dit-on, le seul <b>remède</b> contre les plaies faites par les flèches empoisonnées avec le suc de mancenilier.</i> ",
          "sources": "(R. P. Jean-Baptiste Labat, <i>Voyages aux iles françaises de l'Amérique</i>, nouvelle édition d'après celle de 1722, Paris&#160;: chez Lefebvre &amp; chez A.-J. Ducollet, 1831, page 75)"
        }
      ],
      "plurals": [
        {
          "label": "Masculin",
          "singular": "remède",
          "plural": "remèdes"
        }
      ]
    }
  ],
  "sources": [
    "fr_wik",
    "synonymo_fr",
    "antonymes_org"
  ],
  "phoneme": "/ʁəmɛd/",
  "pronunciation": {
    "audio": "https://upload.wikimedia.org/wikipedia/commons/2/27/Fr-rem%C3%A8de.ogg",
    "credits": "https://commons.wikimedia.org/w/index.php?curid=3043985"
  },
  "conjugations": {}
}
```

Here are the specifications of each field :

* `synonyms` (`[]string`): List of synonyms
* `antonyms` (`[]string`): List of antonyms
* `etymologies` (`[]string`): List of etymologies
* `definitions` (`[]{}`): List of objects containing a word definition
  * `gender` (`string`): The gender of defined word
  * `nature` (`string`): The grammar class of defined word
  * `explanations` (`[]string`): List of possible explanation of defined word
  * `examples` (`[]string`): List of examples sentences using this word (NOT IMPLEMENTED)
* `plurals` (`{}[]`): The word plurals
  * `label`: A label related to the type of the plural
  * `singular`: The word as singular
  * `plural`: The plural of the word
* `source` (`string[]`):A list of sources ids, to be displayed in interface. Their urls and link can be found at [app/src/functions/sources.ts](https://github.com/camarm-dev/remede/tree/main/app/src/functions/sources.ts). Sources are also described at Database Credits page.
* `phoneme` (`string`): International Phonetic Alphabet pronunciation of the word
* `pronunciation` (`{}`): Word pronunications audios
  * `audio` (`string`): Word audio URL
  * `credits` (`string`): Word credits URL
* `conjugations` (`{}`): Object containing word's conjugations
  * `[mode name]` (`{}`): Object containing conjugations' tenses for mode
    * `[tense name]` (`{}`): Object containing subjects of tense
      * `[subject]` (`string`): Verbal form (of `mode, tense, subject`)

# Dataset

The `data` folder is destined to the linguistics resources used by Remède.

* Folder `fr/`
  * `words.txt`: List of \~1 000 000 words, semi separated
  * `ipa.json`: For a key 'word', returns his IPA
    * Generated from `data/IPA.txt`: a text file of format `[word]\t[ipa]` by `scripts/pre_generate_ressources.py`
* The sames resources, for each locale are situated in the folders `en` ect...

{% hint style="info" %}
The `data/remede.db` file is not included in git files, see Setup to download it.
{% endhint %}

* `data/remede.schema.json`: JSON schema of Remède document
* `data/custom_words.json`: File to add custom words... The words documents must follow the Remède Document Schema
  * `data/custom_words.schema.json`: its JSON schema
* `data/remede.db`: A sqlite database ([reference](https://docs.remede.camarm.fr/database/database/document-schema)) (french)&#x20;
* `data/remede.[locale].db`: A sqlite database ([reference](https://docs.remede.camarm.fr/database/database/database-schema)) (for locale, eg `remede.en.db`)&#x20;
* `data/drime.db`: The [Open Lexicon](http://lexique.org/shiny/openlexicon/) french database rewrote by the project [drime](https://a3nm.net/git/drime/files.html). Useful to get precise word metadata like syllables.

# Rimes

## How it work ?

Remède is able to serve a **rhymes dictionary** using its database.

It uses the field **phoneme** to know which words ends with the same sound. The query looks like (with phoneme `e`)

```sql
SELECT * FROM dictionary WHERE phoneme LIKE '%e'
```

TODO: more precision with elide ect
