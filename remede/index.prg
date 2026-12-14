&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& remede : index DuckDB du dictionnaire (construit une fois à côté de la base SQLite).
&&
&& Table remede_idx.mots : id (rowid dans la base SQLite), mot, min (minuscules), cle (sans
&& accents ni ligatures), ph1 / ph2 (code phonétique français, double métaphone de
&& fr.sonaliwan.soundex.FrenchDoubleMetaphone), lg (longueur de cle), poids (taille de la
&& fiche : sert à classer les propositions), nature, simple (mot d'un seul tenant).

fonction RMD_FORMAT_INDEX() : chaine
retourner "remede-index-2"

procedure RMD_MACROS()
  && Macros DuckDB de la session (temporaires) : clé sans accents et codes phonétiques.
  requete("CREATE OR REPLACE TEMP MACRO rmd_cle(w) AS strip_accents(replace(replace(replace(replace(replace(replace(lower(w), 'œ', 'oe'), 'æ', 'ae'), '’', ''''), 'ʼ', ''''), 'ß', 'ss'), 'ﬁ', 'fi'))")
  requete("CREATE OR REPLACE TEMP MACRO rmd_norm(w) AS regexp_replace(upper(rmd_cle(w)), '[^A-Z]', '', 'g')")
  && prétraitement (digrammes, nasales, h muet, finales muettes), dans l'ordre de la version Java
  locale regles = {{"CH", "X"}, {"PH", "F"}, {"GN", "N"}, {"ILL", "Y"}, {"ILLE", "Y"}, {"QU", "K"}, ;
                   {"GU([EIY])", "G\\1"}, {"GE([AOU])", "J\\1"}, {"GI([AOU])", "J\\1"}, {"TI([AEIOUY])", "SI\\1"}, ;
                   {"AIN", "E~"}, {"EIN", "E~"}, {"AN", "A~"}, {"AM", "A~"}, {"EN", "A~"}, {"EM", "A~"}, ;
                   {"IN", "E~"}, {"IM", "E~"}, {"ON", "O~"}, {"OM", "O~"}, {"UN", "U~"}, {"UM", "U~"}, ;
                   {"H", ""}, {"[DTPSX]$", ""}, {"ENT$", ""}}
  requete("CREATE OR REPLACE TEMP MACRO rmd_pre(w) AS " + RMD_CHAINE_REGEX("rmd_norm(w)", regles))
  && variantes : primaire (C doux, G doux) et secondaire (CH/C/G durs, S sonore)
  requete("CREATE OR REPLACE TEMP MACRO rmd_v1(w) AS " + RMD_CHAINE_REGEX("rmd_pre(w)", {{"C([EIY])", "S\\1"}, {"G([EIY])", "J\\1"}}))
  requete("CREATE OR REPLACE TEMP MACRO rmd_v2(w) AS " + RMD_CHAINE_REGEX("replace(rmd_pre(w), 'X', 'K')", ;
          {{"C([EIY])", "S\\1"}, {"C", "K"}, {"G([EIY])", "J\\1"}, {"G", "K"}, {"S([AEIOUY])", "Z\\1"}}))
  && codage : classes de sons, autres lettres retirées, répétitions fusionnées
  locale fusion = {}
  pour chaque l_ dans {"N", "R", "T", "F", "S", "J", "Y", "A"}
    inserer(fusion, {l_ + "+", l_})
  suivant
  requete("CREATE OR REPLACE TEMP MACRO rmd_code(x) AS " + ;
          RMD_CHAINE_REGEX("regexp_replace(translate(x, 'MNLRBDGKPTFVSZXJYWAOEU~', 'NNRRTTTTTTFFSSSJYYAAAAA'), '[^NRTFSJYA]', '', 'g')", fusion))
  requete("CREATE OR REPLACE TEMP MACRO rmd_ph1(w) AS rmd_code(rmd_v1(w))")
  requete("CREATE OR REPLACE TEMP MACRO rmd_ph2(w) AS rmd_code(rmd_v2(w))")
retourner

fonction RMD_CHAINE_REGEX(depart, regles) : chaine
  && regexp_replace(regexp_replace(depart, motif1, rempl1, 'g'), motif2, ...)
  locale e = depart
  pour chaque r dans regles
    e = "regexp_replace(" + e + ", " + RMD_LITTERAL(r[1]) + ", " + RMD_LITTERAL(r[2]) + ", 'g')"
  suivant
retourner e

procedure RMD_DETACHER()
  essayer
    requete("DETACH DATABASE IF EXISTS remede_idx")
  capturer e
  finessayer
retourner

fonction RMD_INDEX_VALIDE() : logique
  && L'index existe et correspond à la base (format, taille de la base).
  si non fichier.existe(RMD_INDEX)
    retourner faux
  finsi
  locale ok = faux
  essayer
    requete("ATTACH " + RMD_LITTERAL(RMD_INDEX) + " AS remede_idx (READ_ONLY)")
    locale m = requete("select format, taille from remede_idx.meta")
    ok = #m = 1 et m[1].format = RMD_FORMAT_INDEX() et m[1].taille = fichier.taille(RMD_CHEMIN)
  capturer e
    ok = faux
  finessayer
  RMD_DETACHER()
retourner ok

procedure RMD_PROGRES(progression, message, fraction)
  si non estnul(progression)
    appeler(progression, message, fraction)
  finsi
retourner

procedure RMD_CONSTRUIRE(chemin_index, progression)
  && Lit les mots de la base SQLite (sans les fiches), les passe à DuckDB par un fichier
  && temporaire, calcule clés et codes phonétiques, trie et indexe.
  locale tsv = fichier.joindre(fichier.dossiertemp(), "remede_mots_" + uuid() + ".tsv")
  locale total = RMD_SQL:premier("select count(*) as n from dictionary").n
  RMD_PROGRES(progression, "Lecture du dictionnaire…", 0)
  locale lignes = {}
  locale n = 0
  locale tab = car(9)
  pour chaque r dans RMD_SQL:lignes("select rowid as id, word, length(document) as poids, nature from dictionary")
    locale w = r.word
    si position(tab, w) = 0 et position(car(10), w) = 0 et position(car(13), w) = 0
      inserer(lignes, chaine(r.id) + tab + w + tab + chaine(r.poids) + tab + chaine(r.nature))
    finsi
    n = n + 1
    si n % 50000 = 0
      RMD_PROGRES(progression, "Lecture du dictionnaire : " + chaine(n) + " / " + chaine(total), 0.6 * n / total)
    finsi
  suivant
  fichier.ecrire(tsv, joindre(lignes, car(10)) + car(10))
  lignes = nul
  RMD_PROGRES(progression, "Calcul des clés et des codes phonétiques…", 0.65)
  locale neuf = chemin_index + ".tmp"
  RMD_SUPPRIMER_BASE(neuf)
  requete("ATTACH " + RMD_LITTERAL(neuf) + " AS remede_neuf")
  essayer
    requete("CREATE TABLE remede_neuf.mots AS SELECT id, mot, min, cle, rmd_ph1(mot) AS ph1, rmd_ph2(mot) AS ph2, " + ;
            "length(cle) AS lg, poids, nature, (strpos(mot, ' ') = 0 AND NOT starts_with(mot, '-')) AS simple " + ;
            "FROM (SELECT id, mot, lower(mot) AS min, rmd_cle(mot) AS cle, poids, nature FROM read_csv(" + RMD_LITTERAL(tsv) + ;
            ", delim = " + RMD_LITTERAL(tab) + ", header = false, quote = '', escape = '', " + ;
            "columns = {'id': 'BIGINT', 'mot': 'VARCHAR', 'poids': 'INTEGER', 'nature': 'VARCHAR'})) ORDER BY cle, mot")
    RMD_PROGRES(progression, "Index…", 0.9)
    requete("CREATE INDEX mots_min ON remede_neuf.mots(min)")
    requete("CREATE INDEX mots_mot ON remede_neuf.mots(mot)")
    requete("CREATE TABLE remede_neuf.meta AS SELECT ? AS format, ? AS source, ?::BIGINT AS taille, current_timestamp AS cree", ;
            RMD_FORMAT_INDEX(), RMD_CHEMIN, fichier.taille(RMD_CHEMIN))
    requete("CHECKPOINT remede_neuf")
  capturer e
    requete("DETACH DATABASE IF EXISTS remede_neuf")
    fichier.supprimer(tsv)
    RMD_SUPPRIMER_BASE(neuf)
    erreur "remede : construction de l'index impossible : " + e
  finessayer
  requete("DETACH DATABASE remede_neuf")
  fichier.supprimer(tsv)
  RMD_SUPPRIMER_BASE(chemin_index)
  fichier.deplacer(neuf, chemin_index)
  RMD_PROGRES(progression, "Index prêt.", 1)
retourner

procedure RMD_SUPPRIMER_BASE(chemin)
  pour chaque f dans {chemin, chemin + ".wal"}
    si fichier.existe(f)
      fichier.supprimer(f)
    finsi
  suivant
retourner
