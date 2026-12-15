&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& remede : dictionnaire français Remède (base SQLite remede1.4.db) pour Lexis+.
&& Fiches d'information sur un mot, et correcteur orthographique (numéro du mot fautif,
&& position, propositions ; résultats en table Lexis+, en JSON façon LanguageTool ou au
&& format « ispell -a » des correcteurs).
&&
&&   remede = paquet("remede")
&&   remede.ouvrir("remede1.4.db")                 && index construit au premier appel
&&   ? remede.fichemarkdown("maison")
&&   ? remede.verifierjson("Les enfant jouet dans la maisn.")
&&
&& La base SQLite n'est jamais modifiée : un index DuckDB (remede1.4.index.duckdb) est
&& construit à côté d'elle au premier appel (une minute environ), puis réutilisé.

globale RMD_SQL         && base SQLite du dictionnaire
globale RMD_CHEMIN      && chemin de la base
globale RMD_INDEX       && chemin de l'index DuckDB
globale RMD_PRET        && vrai après ouvrir()
globale RMD_SOURCES     && liens des sources (Wiktionnaire...)
globale RMD_CACHE_SUG   && propositions déjà calculées (mot -> liste)
RMD_PRET = faux
RMD_CACHE_SUG = {}

fonction VERSION() : chaine
retourner "remede 1.1 (Lexis+)"

&& --- ouverture -----------------------------------------------------------------------

fonction OUVRIR(chemin : chaine, options)
  && Ouvre le dictionnaire. options (facultatif) :
  &&   index = chemin de l'index DuckDB (défaut : <base>.index.duckdb à côté de la base)
  &&   progression = @PROC(message, fraction) appelée pendant la construction de l'index
  &&   reconstruire = vrai pour refaire l'index
  && Renvoie {mots, index, construit} ; erreur si la base est introuvable.
  si estnul(options)
    options = {}
  finsi
  si non fichier.existe(chemin)
    erreur "remede : base introuvable : " + chemin
  finsi
  RMD_CHEMIN = fichier.absolu(chemin)
  RMD_SQL = sqlite.ouvrir(RMD_CHEMIN)
  locale ix = options["index"]
  si estnul(ix)
    ix = options.index
  finsi
  si estnul(ix)
    ix = RMD_SANS_EXTENSION(RMD_CHEMIN) + ".index.duckdb"
  finsi
  RMD_INDEX = fichier.absolu(ix)
  RMD_MACROS()
  locale construit = faux
  RMD_DETACHER()
  si options.reconstruire = vrai ou non RMD_INDEX_VALIDE()
    RMD_CONSTRUIRE(RMD_INDEX, options.progression)
    construit = vrai
  finsi
  requete("ATTACH IF NOT EXISTS " + RMD_LITTERAL(RMD_INDEX) + " AS remede_idx (READ_ONLY)")
  RMD_SOURCES = {}
  pour chaque s dans RMD_SQL:requete("select identifier, label, url from sources")
    RMD_SOURCES[s.identifier] = {libelle = s.label, url = s.url}
  suivant
  RMD_PRET = vrai
  RMD_CACHE_SUG = {}
  locale n = valeursql("select count(*) from remede_idx.mots")
retourner {mots = n, index = RMD_INDEX, construit = construit}

procedure FERMER()
  && Ferme la base et détache l'index.
  si RMD_PRET
    RMD_DETACHER()
    RMD_SQL:fermer()
    RMD_PRET = faux
  finsi
retourner

procedure RMD_VERIFIER_OUVERT()
  si non RMD_PRET
    erreur "remede : appeler d'abord remede.ouvrir(chemin de remede1.4.db)"
  finsi
retourner

&& --- fiches ---------------------------------------------------------------------------

fonction EXISTE(mot : chaine) : logique
  && Vrai si le mot figure tel quel dans le dictionnaire (ou en minuscules).
  RMD_VERIFIER_OUVERT()
  locale m = RMD_NORMALISER(mot)
  locale r = requete("select mot from remede_idx.mots where min = ?", minuscule(m))
  pour chaque x dans r
    si x.mot = m ou x.mot = minuscule(m)
      retourner vrai
    finsi
  suivant
retourner faux

fonction FICHES(mot : chaine) : table
  && Toutes les entrées correspondant au mot : forme exacte, sinon même mot en minuscules,
  && sinon même mot sans accents (les plus riches d'abord). Liste de fiches (voir FICHE).
  RMD_VERIFIER_OUVERT()
  locale m = RMD_NORMALISER(rogner(mot))
  locale ids = requete("select id from remede_idx.mots where mot = ? order by poids desc", m)
  si #ids = 0
    ids = requete("select id from remede_idx.mots where min = ? order by poids desc", minuscule(m))
  finsi
  si #ids = 0
    ids = requete("select id from remede_idx.mots where cle = rmd_cle(?) order by poids desc limit 5", m)
  finsi
  locale res = {}
  pour chaque i dans ids
    locale f = RMD_FICHE_ID(i.id)
    si non estnul(f)
      inserer(res, f)
    finsi
  suivant
retourner res

fonction FICHE(mot : chaine)
  && Fiche du mot, ou nul : {mot, phoneme, nature, syllabes, syllabes_min, syllabes_max,
  && elidable, feminin, definitions, synonymes, antonymes, etymologies, pluriels,
  && conjugaisons, sources, document} ; document : le JSON d'origine décodé.
  locale l_ = FICHES(mot)
  si #l_ = 0
    retourner nul
  finsi
retourner l_[1]

fonction RMD_FICHE_ID(id)
  locale r = RMD_SQL:premier("select word, phoneme, nature, syllables, min_syllables, max_syllables, elidable, feminine, document from dictionary where rowid = ?", id)
  si estnul(r)
    retourner nul
  finsi
  locale doc = nul
  essayer
    doc = json.decoder(r.document, vrai)        && clefs exactes (modes, temps, personnes)
  capturer e
    doc = nul
  finessayer
  si type(doc) <> "table"
    doc = {}
  finsi
  locale f = {mot = r.word, phoneme = r.phoneme, nature = r.nature, syllabes = r.syllables, ;
              syllabes_min = r.min_syllables, syllabes_max = r.max_syllables, ;
              elidable = (r.elidable = 1 ou r.elidable = vrai), feminin = (r.feminine = 1 ou r.feminine = vrai), ;
              document = doc}
  && document : clefs d'origine en minuscules (doc["definitions"], def["explanations"]...)
  f.definitions = RMD_LISTE(doc["definitions"])
  f.synonymes = RMD_LISTE(doc["synonyms"])
  f.antonymes = RMD_LISTE(doc["antonyms"])
  f.etymologies = RMD_LISTE(doc["etymologies"])
  f.pluriels = RMD_LISTE(doc["plurals"])
  f.conjugaisons = RMD_LISTE(doc["conjugations"])
  f.sources = RMD_LISTE(doc["sources"])
  si type(doc["phoneme"]) = "chaine" et doc["phoneme"] <> ""
    f.prononciation = doc["phoneme"]
  sinon
    f.prononciation = "/" + r.phoneme + "/"
  finsi
retourner f

fonction RMD_LISTE(v) : table
  si type(v) = "table"
    retourner v
  finsi
retourner {}

fonction FICHEMARKDOWN(mot : chaine, options) : chaine
  && Fiche en Markdown (pour interface.markdown) : définitions, exemples, synonymes,
  && antonymes, étymologies, pluriels, conjugaison, sources. Les mots cités sont des liens
  && « mot:<mot> » (sursélection de la visionneuse : ev.texte). options : {exemples = 3,
  && conjugaison = vrai, toutes = vrai (toutes les entrées homographes)}.
  si estnul(options)
    options = {}
  finsi
  locale fs = FICHES(mot)
  si #fs = 0
    locale md = "# " + RMD_ECHAPPER(mot) + car(10) + car(10) + "*Mot introuvable dans le dictionnaire.*" + car(10)
    locale sg = SUGGESTIONS(mot, 8)
    si #sg > 0
      locale liens = {}
      pour chaque s dans sg
        inserer(liens, RMD_LIEN(s))
      suivant
      md = md + car(10) + "Vouliez-vous dire : " + joindre(liens, ", ") + " ?" + car(10)
    finsi
    retourner md
  finsi
  locale morceaux = {}
  pour i = 1 a #fs
    si i = 1 ou options.toutes <> faux
      inserer(morceaux, RMD_MARKDOWN(fs[i], options))
    finsi
  suivant
retourner joindre(morceaux, car(10) + "---" + car(10) + car(10))

&& --- orthographe ----------------------------------------------------------------------

fonction SUGGESTIONS(mot : chaine, nombre) : table
  && Propositions pour un mot (les plus probables d'abord) : même mot sans accents, fautes
  && de frappe (Damerau-Levenshtein ≤ 2), même son (code phonétique français). Elles suivent
  && la casse du mot : « Maisn » -> « Maison », « MAISN » -> « MAISON ».
  RMD_VERIFIER_OUVERT()
  si estnul(nombre)
    nombre = 6
  finsi
  locale m = RMD_NORMALISER(mot)
  locale cle_cache = m + "|" + chaine(nombre)
  si non estnul(RMD_CACHE_SUG[cle_cache])
    retourner copier(RMD_CACHE_SUG[cle_cache])
  finsi
  locale res = RMD_CASSE(RMD_PROPOSER(m, nombre), m)
  RMD_CACHE_SUG[cle_cache] = res
retourner copier(res)

fonction RMD_SUG(w, n) : table
  && propositions (aucune si n <= 0 : vérification rapide, pour souligner les fautes)
  si n <= 0
    retourner {}
  finsi
retourner SUGGESTIONS(w, n)

fonction VERIFIER(texte : chaine, options) : table
  && Vérifie l'orthographe d'un texte. Renvoie la liste des mots inconnus :
  &&   {numero, mot, debut, longueur, suggestions}
  && numero : rang du mot dans le texte (1 = premier mot ; les nombres comptent),
  && debut : position du premier caractère (1 = début du texte), longueur en caractères.
  && options : {suggestions = 5 (0 : aucune, vérification rapide), ignorer = {mots...},
  && majuscules = vrai (ignore les mots entièrement en majuscules, sigles)}
  RMD_VERIFIER_OUVERT()
  si estnul(options)
    options = {}
  finsi
  locale nsug = sisinon(estnul(options.suggestions), 5, options.suggestions)
  locale ignorer = {}
  si type(options.ignorer) = "table"
    pour chaque w dans options.ignorer
      ignorer[minuscule(RMD_NORMALISER(w))] = vrai
    suivant
  finsi
  locale mots = MOTS(texte)
  && formes à chercher en une seule requête
  locale formes = {}
  pour chaque t dans mots
    si non t.nombre
      pour chaque f dans RMD_FORMES(t.mot)
        formes[minuscule(f)] = vrai
      suivant
    finsi
  suivant
  locale connus = RMD_CONNUS(clefs(formes))
  locale erreurs = {}
  pour chaque t dans mots
    si t.nombre
      boucler
    finsi
    locale w = RMD_NORMALISER(t.mot)
    si ignorer[minuscule(w)] = vrai
      boucler
    finsi
    si options.majuscules <> faux et longueur(w) > 1 et w = majuscule(w) et w <> minuscule(w)
      boucler
    finsi
    si RMD_ACCEPTE(w, connus)
      boucler
    finsi
    && élision (l', qu', jusqu'...) : vérifier le reste
    locale el = RMD_ELISION(w)
    si non estnul(el)
      si RMD_ACCEPTE(el.reste, connus)
        boucler
      finsi
      inserer(erreurs, {numero = t.numero, mot = souschaine(t.mot, longueur(el.prefixe) + 1), debut = t.debut + longueur(el.prefixe), ;
                        longueur = longueur(el.reste), ;
                        suggestions = RMD_SUG(el.reste, nsug)})
      boucler
    finsi
    && mot composé : chaque partie
    si contient(w, "-")
      locale parties = decouper(w, "-")
      locale ok = vrai
      pour chaque p dans parties
        si p <> "" et non RMD_ACCEPTE(p, connus)
          ok = faux
        finsi
      suivant
      si ok
        boucler
      finsi
      && signale la première partie inconnue (avec le mot entier dans les propositions)
      locale pos = t.debut
      pour chaque p dans parties
        si p <> "" et non RMD_ACCEPTE(p, connus)
          locale sg = RMD_SUG(w, nsug)
          si #sg = 0
            sg = RMD_SUG(p, nsug)
            inserer(erreurs, {numero = t.numero, mot = p, debut = pos, longueur = longueur(p), suggestions = sg})
          sinon
            inserer(erreurs, {numero = t.numero, mot = t.mot, debut = t.debut, longueur = t.longueur, suggestions = sg})
          finsi
          sortir
        finsi
        pos = pos + longueur(p) + 1
      suivant
      boucler
    finsi
    inserer(erreurs, {numero = t.numero, mot = t.mot, debut = t.debut, longueur = t.longueur, ;
                      suggestions = RMD_SUG(w, nsug)})
  suivant
retourner erreurs

fonction VERIFIERJSON(texte : chaine, options) : chaine
  && Résultat de VERIFIER au format JSON des correcteurs (proche de LanguageTool) :
  && {"language":{...}, "matches":[{"message", "shortMessage", "offset", "length",
  &&   "wordIndex", "word", "replacements":[{"value"}], "context":{...}, "rule":{...}}]}
  && offset : position à partir de 0 (en caractères), wordIndex : numéro du mot (à partir de 1).
  locale errs = VERIFIER(texte, options)
  locale matches = {}
  pour chaque e dans errs
    locale reps = {}
    pour chaque s dans e.suggestions
      locale r = {}
      r["value"] = s
      inserer(reps, r)
    suivant
    locale m = {}
    m["message"] = "Faute d'orthographe possible : « " + e.mot + " » ne figure pas dans le dictionnaire."
    m["shortMessage"] = "Faute d'orthographe"
    m["offset"] = e.debut - 1
    m["length"] = e.longueur
    m["wordIndex"] = e.numero
    m["word"] = e.mot
    m["replacements"] = reps
    m["context"] = RMD_CONTEXTE(texte, e.debut, e.longueur)
    locale rule = {}
    rule["id"] = "REMEDE_ORTHOGRAPHE"
    rule["description"] = "Mot absent du dictionnaire Remède"
    rule["issueType"] = "misspelling"
    locale cat = {}
    cat["id"] = "TYPOS"
    cat["name"] = "Faute de frappe possible"
    rule["category"] = cat
    m["rule"] = rule
    inserer(matches, m)
  suivant
  locale lang = {}
  lang["name"] = "French"
  lang["code"] = "fr"
  locale sw = {}
  sw["name"] = "remede"
  sw["version"] = "1.1"
  locale res = {}
  res["software"] = sw
  res["language"] = lang
  res["matches"] = matches
retourner json(res)

fonction VERIFIERISPELL(texte : chaine, options) : chaine
  && Résultat au format du protocole « ispell -a » / hunspell -a (mode concis) : pour chaque
  && ligne du texte, une ligne par mot inconnu puis une ligne vide :
  &&   & <mot> <nombre> <position>: <proposition>, <proposition>...
  &&   # <mot> <position>                 (aucune proposition)
  && position : à partir de 0 dans la ligne.
  locale sortie = {"@(#) International Ispell Version 3.2.06 (but really remede 1.1)"}
  pour chaque ligne dans decouper(remplacertexte(texte, car(13), ""), car(10))
    pour chaque e dans VERIFIER(ligne, options)
      si #e.suggestions > 0
        inserer(sortie, "& " + e.mot + " " + chaine(#e.suggestions) + " " + chaine(e.debut - 1) + ": " + joindre(e.suggestions, ", "))
      sinon
        inserer(sortie, "# " + e.mot + " " + chaine(e.debut - 1))
      finsi
    suivant
    inserer(sortie, "")
  suivant
retourner joindre(sortie, car(10))

fonction CORRIGER(texte : chaine, erreur, remplacement : chaine) : chaine
  && Texte avec le mot fautif (un élément de VERIFIER) remplacé.
retourner souschaine(texte, 1, erreur.debut - 1) + remplacement + souschaine(texte, erreur.debut + erreur.longueur)

fonction COMPLETER(debut : chaine, nombre) : table
  && Mots commençant par debut (sans tenir compte des accents), les plus courants d'abord.
  RMD_VERIFIER_OUVERT()
  si estnul(nombre)
    nombre = 20
  finsi
  locale res = {}
  pour chaque r dans requete("select mot from remede_idx.mots where simple and starts_with(cle, rmd_cle(?)) order by poids desc, mot limit ?", debut, nombre)
    inserer(res, r.mot)
  suivant
retourner res
