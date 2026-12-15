&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& remede_demo : exemple d'utilisation de la bibliothèque remede (lib/remede.lxb).
&&   onglet « Fiche »       : fiche d'un mot (liens cliquables vers les mots cités)
&&   onglet « Orthographe » : vérification d'un texte, propositions cliquables, JSON, ispell
&& La base remede1.4.db est cherchée dans le dossier du programme, puis dans la variable
&& d'environnement REMEDE_DB ; sinon elle est demandée.

globale ui
globale remede
globale fen
globale D            && contrôles et état de l'exemple
ui = paquet("interface")
ui.icone(fichier.joindre(systeme.dossierprogramme(), "lib", "remede.png"))   && icône des fenêtres
ouvrirbase(":memoire:")              && base DuckDB de travail (l'index y est attaché)
remede = paquet("remede")
D = {pret = faux, erreurs = {}, historique = {}}

fen = ui.fenetre{titre = "Remède — dictionnaire et orthographe", largeur = 1100, hauteur = 800, disposition = "bordure"}
D.etat = fen:ajouter(ui.etiquette("Ouverture du dictionnaire…"))
D.etat.ancrage = "bas"
locale ong = fen:ajouter(ui.onglets())
ong.ancrage = "centre"

&& --- onglet Fiche
locale p1 = ong:ajouterpage("Fiche", "bordure")
locale r1 = p1:ajouter(ui.rangee())
r1.ancrage = "haut"
r1.marge = 4
D.mot = r1:ajouter(ui.saisie{indication = "Mot à chercher (Entrée)"})
D.mot.poids = 1
D.mot.surtouchebas = @TOUCHE_MOT
locale bp = r1:ajouter(ui.bouton("◀"))
bp.surclic = @PRECEDENT
locale bf = r1:ajouter(ui.bouton("Fiche"))
bf.surclic = @CHERCHER
D.fiche = p1:ajouter(ui.markdown("Saisissez un mot, puis Entrée."))
D.fiche.ancrage = "centre"
D.fiche.surselection = @LIEN

&& --- onglet Orthographe
locale p2 = ong:ajouterpage("Orthographe", "bordure")
locale r2 = p2:ajouter(ui.rangee())
r2.ancrage = "haut"
r2.marge = 4
locale bv = r2:ajouter(ui.bouton("Vérifier"))
bv.surclic = @VERIFIER
D.format = r2:ajouter(ui.combo({"Liste", "JSON", "ispell"}))
D.format.surselection = @VERIFIER
r2:ajouter(ui.etiquette("  Cliquez sur une proposition pour corriger le texte."))
locale sep = p2:ajouter(ui.separateur{vertical = faux, position = 0.4})
sep.ancrage = "centre"
D.texte = sep:ajouter(ui.saisie{multiligne = vrai, texte = "Les enfant jouaient dans la maisn. Il était une foi un otomobile rouje qui roulait sur la route de la farmacie, aujourdhui comme hier, avec un langaje parrallèle et un acceuil chaleureux."})
D.resultat = sep:ajouter(ui.markdown(""))
D.resultat.surselection = @CORRECTION

ui.minuterie(100, @DEMARRER, faux)
ui.executer()
remede.fermer()

&& --- ouverture du dictionnaire (index construit au premier lancement)

procedure DEMARRER(ev)
  locale chemin = fichier.joindre(systeme.dossierprogramme(), "remede1.4.db")
  si non fichier.existe(chemin)
    chemin = systeme.env("REMEDE_DB")
  finsi
  si estnul(chemin) ou chemin = "" ou non fichier.existe(chemin)
    chemin = ui.ouvrirfichier{titre = "Base Remède (remede1.4.db)", filtre = "*.db"}
  finsi
  si estnul(chemin)
    D.etat.texte = "Aucune base : relancez l'exemple avec remede1.4.db dans son dossier."
    retourner
  finsi
  essayer
    locale info = remede.ouvrir(chemin, {progression = @PROGRES})
    D.pret = vrai
    D.etat.texte = "Dictionnaire : " + chaine(info.mots) + " mots" + sisinon(info.construit, " (index construit)", "") + " — " + remede.version()
    AFFICHER_FICHE("dictionnaire")
    VERIFIER(nul)
  capturer e
    D.etat.texte = "Erreur : " + e
  finessayer
retourner

procedure PROGRES(message, fraction)
  D.etat.texte = "Premier lancement, construction de l'index : " + message + " (" + chaine(arrondi(fraction * 100)) + " %)"
retourner

&& --- fiches

procedure TOUCHE_MOT(ev)
  si ev.touche = 13 ou ev.touche = 1073741912
    CHERCHER(ev)
  finsi
retourner

procedure CHERCHER(ev)
  si D.pret et rogner(D.mot.texte) <> ""
    AFFICHER_FICHE(rogner(D.mot.texte))
  finsi
retourner

procedure AFFICHER_FICHE(mot)
  D.mot.texte = mot
  inserer(D.historique, mot)
  D.fiche.valeur = remede.fichemarkdown(mot, {exemples = 2})
retourner

procedure PRECEDENT(ev)
  si #D.historique > 1
    retirer(D.historique)
    locale m = retirer(D.historique)
    AFFICHER_FICHE(m)
  finsi
retourner

procedure LIEN(ev)
  locale u = ev.texte
  si commencepar(u, "mot:")
    AFFICHER_FICHE(remplacertexte(souschaine(u, 5), "%20", " "))
  sinon
    D.etat.texte = "Lien externe : " + u
  finsi
retourner

&& --- orthographe

procedure VERIFIER(ev)
  si non D.pret
    retourner
  finsi
  locale t = D.texte.texte
  locale formats = {"Liste", "JSON", "ispell"}
  locale f = formats[max(1, valeur(chaine(D.format.valeur)))]      && valeur : rang choisi
  si f = "JSON"
    D.resultat.valeur = "```json" + car(10) + json.encoder(json.decoder(remede.verifierjson(t), vrai), vrai) + car(10) + "```"
    retourner
  finsi
  si f = "ispell"
    D.resultat.valeur = "```" + car(10) + remede.verifierispell(t) + car(10) + "```"
    retourner
  finsi
  locale t0 = horodatage()
  D.erreurs = remede.verifier(t, {suggestions = 6})
  locale md = {}
  inserer(md, "**" + chaine(#D.erreurs) + "** mot(s) inconnu(s) sur " + chaine(#remede.mots(t)) + " — " + chaine(arrondi((horodatage() - t0) * 1000)) + " ms")
  inserer(md, "")
  si #D.erreurs > 0
    inserer(md, "| N° du mot | Mot | Position | Propositions |")
    inserer(md, "| --: | --- | --: | --- |")
    pour i = 1 a #D.erreurs
      locale e = D.erreurs[i]
      locale liens = {}
      pour chaque s dans e.suggestions
        inserer(liens, "[" + s + "](corr:" + chaine(i) + ":" + remplacertexte(s, " ", "%20") + ")")
      suivant
      inserer(md, "| " + chaine(e.numero) + " | **" + e.mot + "** | " + chaine(e.debut) + " | " + sisinon(#liens = 0, "—", joindre(liens, ", ")) + " |")
    suivant
  finsi
  D.resultat.valeur = joindre(md, car(10))
retourner

procedure CORRECTION(ev)
  && lien « corr:<n>:<proposition> » : remplace le n-ième mot inconnu puis revérifie
  locale u = ev.texte
  si non commencepar(u, "corr:")
    retourner
  finsi
  locale reste = souschaine(u, 6)
  locale p = position(":", reste)
  locale i = valeur(gauche(reste, p - 1))
  locale s = remplacertexte(souschaine(reste, p + 1), "%20", " ")
  si i >= 1 et i <= #D.erreurs
    D.texte.texte = remede.corriger(D.texte.texte, D.erreurs[i], s)
    VERIFIER(nul)
  finsi
retourner
