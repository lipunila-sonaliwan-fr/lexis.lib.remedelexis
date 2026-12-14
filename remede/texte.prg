&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& remede : découpage du texte en mots, formes à vérifier, propositions, fiches en Markdown.

&& --- mots ------------------------------------------------------------------------------

fonction MOTS(texte : chaine) : table
  && Mots du texte, dans l'ordre : {numero, mot, debut, longueur, nombre}. Un mot est une
  && suite de lettres et de chiffres ; l'apostrophe et le trait d'union entre deux lettres
  && en font partie (aujourd'hui, l'homme, arc-en-ciel). nombre : le mot contient un chiffre.
  locale cs = caracteres(texte)
  locale n = #cs
  locale res = {}
  locale i = 1
  locale num = 0
  tantque i <= n
    locale c = cs[i]
    si RMD_LETTRE(c) ou RMD_CHIFFRE(c)
      locale d = i
      locale morceaux = {c}
      locale chiffres = RMD_CHIFFRE(c)
      i = i + 1
      tantque i <= n
        locale x = cs[i]
        si RMD_LETTRE(x) ou RMD_CHIFFRE(x)
          inserer(morceaux, x)
          si RMD_CHIFFRE(x)
            chiffres = vrai
          finsi
          i = i + 1
        sinonsi (x = "'" ou x = "’" ou x = "ʼ" ou x = "-") et i < n et RMD_LETTRE(cs[i + 1]) et RMD_LETTRE(cs[i - 1])
          inserer(morceaux, x)
          i = i + 1
        sinon
          sortir
        finsi
      fintantque
      num = num + 1
      inserer(res, {numero = num, mot = joindre(morceaux, ""), debut = d, longueur = i - d, nombre = chiffres})
    sinon
      i = i + 1
    finsi
  fintantque
retourner res

fonction RMD_LETTRE(c) : logique
retourner minuscule(c) <> majuscule(c)

fonction RMD_CHIFFRE(c) : logique
retourner c >= "0" et c <= "9"

fonction RMD_NORMALISER(w) : chaine
  && apostrophes typographiques -> apostrophe droite (celle du dictionnaire)
retourner remplacertexte(remplacertexte(w, "’", "'"), "ʼ", "'")

fonction RMD_ELISION(w)
  && {prefixe, reste} pour un mot élidé (l'homme, qu'il, jusqu'ici...), sinon nul.
  locale mn = minuscule(w)
  pour chaque p dans {"jusqu'", "lorsqu'", "puisqu'", "quoiqu'", "presqu'", "quelqu'", "qu'", ;
                      "l'", "d'", "j'", "m'", "n'", "s'", "t'", "c'"}
    si commencepar(mn, p) et longueur(w) > longueur(p)
      retourner {prefixe = gauche(w, longueur(p)), reste = souschaine(w, longueur(p) + 1)}
    finsi
  suivant
retourner nul

fonction RMD_FORMES(mot) : table
  && Formes à chercher dans le dictionnaire pour juger un mot.
  locale w = RMD_NORMALISER(mot)
  locale res = {w}
  locale el = RMD_ELISION(w)
  si non estnul(el)
    inserer(res, el.reste)
    si contient(el.reste, "-")
      pour chaque p dans decouper(el.reste, "-")
        inserer(res, p)
      suivant
    finsi
  finsi
  si contient(w, "-")
    pour chaque p dans decouper(w, "-")
      inserer(res, p)
      locale e2 = RMD_ELISION(p)
      si non estnul(e2)
        inserer(res, e2.reste)
      finsi
    suivant
  finsi
retourner res

fonction RMD_CONNUS(formes : table) : table
  && {mots = ensemble des entrées trouvées, mins = ensemble de leurs minuscules}
  locale res = {mots = {}, mins = {}}
  locale i = 1
  tantque i <= #formes
    locale lot = {}
    locale marques = {}
    pour j = i a min(#formes, i + 399)
      inserer(lot, formes[j])
      inserer(marques, "?")
    suivant
    pour chaque r dans requete("select mot, min from remede_idx.mots where min in (" + joindre(marques, ", ") + ")", lot)
      res.mots[r.mot] = vrai
      res.mins[r.min] = vrai
    suivant
    i = i + 400
  fintantque
retourner res

fonction RMD_ACCEPTE(w, connus) : logique
  && Mot accepté : forme exacte, ou en minuscules (début de phrase), ou sigle en majuscules.
  si w = ""
    retourner vrai
  finsi
  si connus.mots[w] = vrai ou connus.mots[minuscule(w)] = vrai
    retourner vrai
  finsi
  si w = majuscule(w) et connus.mins[minuscule(w)] = vrai
    retourner vrai
  finsi
  locale el = RMD_ELISION(w)
  si non estnul(el) et RMD_ACCEPTE_SIMPLE(el.reste, connus)
    retourner vrai
  finsi
  si contient(w, "-")
    pour chaque p dans decouper(w, "-")
      si p <> "" et non RMD_ACCEPTE_SIMPLE(p, connus)
        locale e2 = RMD_ELISION(p)
        si estnul(e2) ou non RMD_ACCEPTE_SIMPLE(e2.reste, connus)
          retourner faux
        finsi
      finsi
    suivant
    retourner vrai
  finsi
retourner faux

fonction RMD_ACCEPTE_SIMPLE(w, connus) : logique
  si w = ""
    retourner vrai
  finsi
  si connus.mots[w] = vrai ou connus.mots[minuscule(w)] = vrai
    retourner vrai
  finsi
retourner w = majuscule(w) et connus.mins[minuscule(w)] = vrai

fonction RMD_CASSE(props : table, modele) : table
  && Propositions à la casse du mot d'origine (Début de phrase, SIGLE).
  locale res = {}
  locale vu = {}
  locale tout_maj = longueur(modele) > 1 et modele = majuscule(modele) et modele <> minuscule(modele)
  locale init_maj = gauche(modele, 1) <> minuscule(gauche(modele, 1))
  pour chaque p dans props
    locale q = p
    si tout_maj
      q = majuscule(p)
    sinonsi init_maj et gauche(p, 1) = minuscule(gauche(p, 1))
      q = majuscule(gauche(p, 1)) + souschaine(p, 2)
    finsi
    si vu[q] <> vrai
      vu[q] = vrai
      inserer(res, q)
    finsi
  suivant
retourner res

fonction RMD_CONTEXTE(texte, debut, lg) : table
  && Contexte façon LanguageTool : extrait autour de la faute, position dans l'extrait.
  locale av = max(1, debut - 40)
  locale ap = min(longueur(texte), debut + lg + 39)
  locale c = {}
  c["text"] = souschaine(texte, av, ap - av + 1)
  c["offset"] = debut - av
  c["length"] = lg
retourner c

fonction RMD_PROPOSER(m, nombre) : table
  && Propositions classées : distance d'édition sur le mot sans accents (Damerau-
  && Levenshtein ; préfiltre : lettres communes), écarts d'accents peu pénalisés, bonus au même son (code phonétique),
  && même première lettre, mots les plus documentés (fiche la plus riche) d'abord.
  locale cap = gauche(m, 1) <> minuscule(gauche(m, 1))
  && clés du mot calculées une fois (sinon DuckDB les recalcule pour chaque ligne)
  locale k = requete("select rmd_cle(?) as c, lower(?) as mn, rmd_ph1(?) as p1, rmd_ph2(?) as p2", {m, m, m, m})[1]
  si k.c = ""
    retourner {}
  finsi
  locale c = RMD_LITTERAL(k.c)
  locale p1 = RMD_LITTERAL(k.p1)
  locale p2 = RMD_LITTERAL(k.p2)
  locale n = chaine(longueur(k.c))
  && 1) filtres peu coûteux : longueur, mêmes extrémités (fautes de frappe) ou même son ;
  && 2) Levenshtein (rapide) ; 3) Damerau-Levenshtein (transpositions) sur ce qui reste.
  locale sql = "with base as materialized (select mot, min, cle, poids, " + ;
    "(ph1 = " + p1 + " or ph1 = " + p2 + " or ph2 = " + p1 + " or ph2 = " + p2 + ") as ph " + ;
    "from remede_idx.mots where simple and min <> " + RMD_LITTERAL(k.mn) + " and (" + ;
    "(lg between " + n + " - 2 and " + n + " + 2 and (left(cle, 1) = left(" + c + ", 1) or right(cle, 2) = right(" + c + ", 2))) " + ;
    "or (lg between " + n + " - 3 and " + n + " + 3 and (ph1 = " + p1 + " or ph1 = " + p2 + " or ph2 = " + p1 + " or ph2 = " + p2 + ")))), " + ;
    "lv as materialized (select *, levenshtein(cle, " + c + ") as lev from base), " + ;
    "cand as (select *, case when lev <= 3 then damerau_levenshtein(cle, " + c + ") else lev end as dc, " + ;
    "damerau_levenshtein(min, " + RMD_LITTERAL(k.mn) + ") as dm, (mot <> min) as propre from lv where lev <= 3 or ph) " + ;
    "select mot, min(dc + 0.15 * greatest(dm - dc, 0) + (case when ph then 0 else 0.9 end) " + ;
    "+ (case when left(cle, 1) <> left(" + c + ", 1) then 0.4 else 0 end) " + ;
    "+ (case when propre and not " + sisinon(cap, "true", "false") + " then 0.6 else 0 end) - 0.1 * ln(1 + poids)) as score " + ;
    "from cand where dc <= 2 or (ph and dc <= greatest(3, " + n + " // 2)) " + ;
    "group by mot order by score, mot limit " + chaine(entier(nombre))
  locale res = {}
  pour chaque r dans requete(sql)
    inserer(res, r.mot)
  suivant
retourner res

&& --- fiches en Markdown --------------------------------------------------------------

fonction RMD_MARKDOWN(f, options) : chaine
  locale nl = car(10)
  locale md = {}
  locale nex = sisinon(estnul(options.exemples), 2, options.exemples)
  inserer(md, "# " + RMD_ECHAPPER(f.mot))
  locale tete = {}
  si f.prononciation <> "" et f.prononciation <> "//"
    inserer(tete, "*" + RMD_ECHAPPER(f.prononciation) + "*")
  finsi
  && syllabes : min_syllables / max_syllables (la colonne syllables est moins fiable)
  si f.syllabes_min > 0
    si f.syllabes_max > f.syllabes_min
      inserer(tete, chaine(f.syllabes_min) + " à " + chaine(f.syllabes_max) + " syllabes")
    sinon
      inserer(tete, chaine(f.syllabes_min) + sisinon(f.syllabes_min > 1, " syllabes", " syllabe"))
    finsi
  finsi
  si f.nature <> "" et f.nature <> "0"
    inserer(tete, RMD_NATURES(f.nature))
  finsi
  si #tete > 0
    inserer(md, joindre(tete, " · "))
  finsi
  pour chaque d dans f.definitions
    locale titre = RMD_TEXTE(d["nature"])
    si RMD_TEXTE(d["gender"]) <> ""
      titre = sisinon(titre = "", RMD_TEXTE(d["gender"]), titre + ", " + RMD_TEXTE(d["gender"]))
    finsi
    inserer(md, "## " + sisinon(titre = "", "Définition", RMD_ECHAPPER(titre)))
    locale k = 0
    pour chaque ex dans RMD_LISTE(d["explanations"])
      si type(ex) = "chaine"
        k = k + 1
        inserer(md, chaine(k) + ". " + RMD_HTML_MD(ex))
      sinon
        RMD_SOUS_LISTE(md, ex, "   ")
      finsi
    suivant
    locale exs = RMD_LISTE(d["examples"])
    si #exs > 0 et nex > 0
      inserer(md, "")
    finsi
    pour i = 1 a min(#exs, nex)
      locale e = exs[i]
      inserer(md, "> " + RMD_HTML_MD(RMD_TEXTE(e["content"])) + " " + RMD_HTML_MD(RMD_TEXTE(e["sources"])))
      inserer(md, "")
    suivant
  suivant
  RMD_LIENS_MD(md, "Synonymes", f.synonymes)
  RMD_LIENS_MD(md, "Antonymes", f.antonymes)
  si #f.etymologies > 0
    inserer(md, "## Étymologie")
    locale k2 = 0
    pour chaque e dans f.etymologies
      si type(e) = "chaine"
        k2 = k2 + 1
        inserer(md, chaine(k2) + ". " + RMD_HTML_MD(e))
      finsi
    suivant
  finsi
  si #f.pluriels > 0
    inserer(md, "## Nombre")
    inserer(md, "| Singulier | Pluriel |")
    inserer(md, "| --- | --- |")
    pour chaque p dans f.pluriels
      inserer(md, "| " + RMD_CELLULE(p["singular"]) + " | " + RMD_CELLULE(p["plural"]) + " |")
    suivant
  finsi
  si options.conjugaison <> faux et nbelements(f.conjugaisons) > 0
    RMD_CONJUGAISON_MD(md, f.conjugaisons)
  finsi
  && sources
  locale src = {}
  pour chaque s dans f.sources
    locale so = RMD_SOURCES[s]
    si non estnul(so)
      locale lib = so.libelle
      si commencepar(lib, "definition.")
        lib = sisinon(lib = "definition.synonyms", "Synonymes", sisinon(lib = "definition.antonyms", "Antonymes", sisinon(lib = "definition.conjugation", "Conjugaison", lib)))
      finsi
      inserer(src, "[" + RMD_ECHAPPER(lib) + "](" + remplacertexte(so.url, "{word}", url(f.mot)) + ")")
    finsi
  suivant
  si #src > 0
    inserer(md, "")
    inserer(md, "*Sources :* " + joindre(src, " · "))
  finsi
  && lignes vides autour des titres et des tableaux (Markdown plus sûr)
  locale sortie = {}
  pour chaque l_ dans md
    si commencepar(l_, "#")
      si #sortie > 0 et sortie[#sortie] <> ""
        inserer(sortie, "")
      finsi
      inserer(sortie, l_)
      inserer(sortie, "")
    sinon
      inserer(sortie, l_)
    finsi
  suivant
retourner joindre(sortie, nl) + nl

procedure RMD_SOUS_LISTE(md, l_, retrait)
  pour chaque x dans l_
    si type(x) = "chaine"
      inserer(md, retrait + "- " + RMD_HTML_MD(x))
    sinonsi type(x) = "table"
      RMD_SOUS_LISTE(md, x, retrait + "  ")
    finsi
  suivant
retourner

procedure RMD_LIENS_MD(md, titre, mots)
  si #mots = 0
    retourner
  finsi
  locale liens = {}
  pour chaque m dans mots
    si type(m) = "chaine"
      inserer(liens, RMD_LIEN(m))
    finsi
  suivant
  inserer(md, "## " + titre)
  inserer(md, joindre(liens, ", "))
retourner

procedure RMD_CONJUGAISON_MD(md, conj)
  inserer(md, "## Conjugaison")
  pour chaque mode, temps dans conj
    si type(temps) <> "table"
      boucler
    finsi
    inserer(md, "### " + RMD_ECHAPPER(mode))
    && tableaux de 4 temps au plus : personne | temps 1 | temps 2 ...
    locale noms = {}
    pour chaque tnom, formes dans temps
      inserer(noms, tnom)
    suivant
    locale debut_ = 1
    tantque debut_ <= #noms
      locale fin_ = min(#noms, debut_ + 3)
      locale entete = "|"
      locale sep = "|"
      locale personnes = {}
      locale vues = {}
      pour j = debut_ a fin_
        entete = entete + " " + RMD_ECHAPPER(noms[j]) + " |"
        sep = sep + " --- |"
      suivant
      && lignes : le n-ième élément de chaque temps (les personnes varient : je / j')
      locale maxl = 0
      pour j = debut_ a fin_
        maxl = max(maxl, nbelements(temps[noms[j]]))
      suivant
      inserer(md, entete)
      inserer(md, sep)
      pour ligne = 1 a maxl
        locale r = "|"
        pour j = debut_ a fin_
          locale cellules = {}
          pour chaque pers, forme dans temps[noms[j]]
            inserer(cellules, sisinon(pers = "", "", sisinon(finitpar(pers, "'"), pers, pers + " ")) + RMD_TEXTE(forme))
          suivant
          r = r + " " + sisinon(ligne <= #cellules, RMD_ECHAPPER_CELLULE(sisinon(ligne <= #cellules, cellules[ligne], "")), "") + " |"
        suivant
        inserer(md, r)
      suivant
      inserer(md, "")
      debut_ = fin_ + 1
    fintantque
  suivant
retourner

fonction RMD_TEXTE(v) : chaine
  si type(v) = "chaine"
    retourner v
  finsi
  si estnul(v)
    retourner ""
  finsi
retourner chaine(v)

fonction RMD_LIEN(mot) : chaine
  && Lien cliquable vers la fiche d'un mot (interface.markdown : ev.texte = "mot:...").
retourner "[" + RMD_ECHAPPER(mot) + "](mot:" + remplacertexte(remplacertexte(mot, ")", ""), " ", "%20") + ")"

fonction RMD_NATURES(codes) : chaine
  locale noms = {NOM = "nom", VER = "verbe", ADJ = "adjectif", ADV = "adverbe", AUX = "auxiliaire", ;
                 PRE = "préposition", CON = "conjonction", PRO = "pronom", ART = "article", ;
                 ONO = "onomatopée", LIA = "liaison"}
  locale res = {}
  pour chaque c dans decouper(codes, ",")
    locale k = majuscule(rogner(c))
    locale n = noms[k]
    inserer(res, sisinon(estnul(n), minuscule(k), n))
  suivant
retourner joindre(res, ", ")

fonction RMD_ECHAPPER(s) : chaine
  && Échappe les caractères spéciaux du Markdown dans un texte brut.
  locale r = RMD_TEXTE(s)
  locale bs = car(92)
  r = remplacertexte(r, bs, bs + bs)
  pour chaque c dans {"*", "_", "[", "]", "`", "#"}
    r = remplacertexte(r, c, bs + c)
  suivant
retourner r

fonction RMD_ECHAPPER_CELLULE(s) : chaine
retourner remplacertexte(RMD_ECHAPPER(s), "|", car(92) + "|")

fonction RMD_CELLULE(s) : chaine
retourner remplacertexte(RMD_HTML_MD(RMD_TEXTE(s)), "|", car(92) + "|")

fonction RMD_ENTITES(s) : chaine
  && Décode les entités HTML (&#160; &#x2019; &amp; &lt; ...).
  si position("&", s) = 0
    retourner s
  finsi
  locale noms = {}
  noms["amp"] = "&"
  noms["lt"] = "<"
  noms["gt"] = ">"
  noms["quot"] = car(34)
  noms["apos"] = "'"
  noms["nbsp"] = car(160)
  locale res = ""
  locale reste = s
  tantque vrai
    locale p = position("&", reste)
    si p = 0
      sortir
    finsi
    res = res + gauche(reste, p - 1)
    reste = souschaine(reste, p)
    locale q = position(";", reste)
    locale fait = faux
    si q > 2 et q <= 10
      locale ent = souschaine(reste, 2, q - 2)
      locale v = nul
      si commencepar(ent, "#x") ou commencepar(ent, "#X")
        v = RMD_HEX(souschaine(ent, 3))
      sinonsi commencepar(ent, "#")
        v = nombre(souschaine(ent, 2))
      finsi
      si non estnul(v) et v > 0
        res = res + car(v)
        fait = vrai
      sinonsi non estnul(noms[ent])
        res = res + noms[ent]
        fait = vrai
      finsi
    finsi
    si fait
      reste = souschaine(reste, q + 1)
    sinon
      res = res + "&"
      reste = souschaine(reste, 2)
    finsi
  fintantque
retourner res + reste

fonction RMD_HEX(h)
  locale v = 0
  pour chaque c dans caracteres(minuscule(h))
    locale d = position(c, "0123456789abcdef")
    si d = 0
      retourner nul
    finsi
    v = v * 16 + d - 1
  suivant
retourner v

fonction RMD_HTML_MD(s) : chaine
  && Convertit le HTML des fiches en Markdown : <i> -> *...*, <b> -> **...**,
  && <reference href=...>mot</reference> -> lien vers la fiche du mot, autres balises retirées,
  && entités décodées, caractères spéciaux du Markdown échappés.
  locale src = RMD_TEXTE(s)
  locale res = ""
  locale lien = nul         && texte du lien en cours (<reference>)
  tantque src <> ""
    locale p = position("<", src)
    si p = 0
      si estnul(lien)
        res = res + RMD_ECHAPPER(RMD_ENTITES(src))
      sinon
        lien = lien + RMD_ECHAPPER(RMD_ENTITES(src))
      finsi
      sortir
    finsi
    si p > 1
      locale morceau = RMD_ECHAPPER(RMD_ENTITES(gauche(src, p - 1)))
      si estnul(lien)
        res = res + morceau
      sinon
        lien = lien + morceau
      finsi
    finsi
    src = souschaine(src, p)
    locale q = position(">", src)
    si q = 0
      res = res + RMD_ECHAPPER(RMD_ENTITES(src))
      sortir
    finsi
    locale balise = minuscule(rogner(souschaine(src, 2, q - 2)))
    src = souschaine(src, q + 1)
    locale nom = balise
    locale e = position(" ", nom)
    si e > 0
      nom = gauche(nom, e - 1)
    finsi
    && mise en forme (ignorée dans le texte d'un lien)
    si (nom = "i" ou nom = "em" ou nom = "b" ou nom = "strong") et estnul(lien)
      && début de mise en forme collé au texte (« *mot* » et non « * mot* »)
      locale esp = longueur(src) - longueur(rognerg(src))
      res = res + espace(esp) + sisinon(nom = "b" ou nom = "strong", "**", "*")
      src = rognerg(src)
    sinonsi (nom = "/i" ou nom = "/em" ou nom = "/b" ou nom = "/strong") et estnul(lien)
      && fin de mise en forme collée au texte (« *mot* » et non « *mot * »)
      locale espaces = longueur(res) - longueur(rognerd(res))
      res = rognerd(res) + sisinon(nom = "/b" ou nom = "/strong", "**", "*") + espace(espaces)
    sinonsi nom = "br" ou nom = "br/"
      si estnul(lien)
        res = res + " "
      sinon
        lien = lien + " "
      finsi
    sinonsi nom = "reference"
      lien = ""
    sinonsi nom = "/reference"
      si non estnul(lien)
        locale cible = RMD_CIBLE(lien)
        si cible = ""
          res = res + lien
        sinon
          res = res + "[" + lien + "](mot:" + remplacertexte(cible, " ", "%20") + ")"
        finsi
      finsi
      lien = nul
    finsi
  fintantque
  si non estnul(lien)
    res = res + lien
  finsi
retourner rogner(res)

fonction RMD_CIBLE(texte_lien) : chaine
  && Mot visé par un lien : son texte, sans mise en forme ni échappement.
  locale t = texte_lien
  locale bs = car(92)
  pour chaque c dans {"*", "_", "[", "]", "`", "#"}
    t = remplacertexte(t, bs + c, c)
  suivant
  t = remplacertexte(remplacertexte(t, "**", ""), "*", "")
  t = remplacertexte(t, bs + bs, bs)
  t = remplacertexte(t, ")", "")
retourner rogner(t)

fonction RMD_SANS_EXTENSION(chemin) : chaine
  locale ext = fichier.extension(chemin)
  si ext = ""
    retourner chemin
  finsi
  si commencepar(ext, ".")
    retourner gauche(chemin, longueur(chemin) - longueur(ext))
  finsi
retourner gauche(chemin, longueur(chemin) - longueur(ext) - 1)

fonction RMD_LITTERAL(s) : chaine
  && littéral SQL : 'texte' (apostrophes doublées)
retourner "'" + remplacertexte(s, "'", "''") + "'"
