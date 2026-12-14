&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& remede_console : exemple en console de la bibliothèque remede (lib/remede.lxb).
&& Usage : remede_console [chemin de remede1.4.db] (défaut : dossier du programme ou REMEDE_DB)
ouvrirbase(":memoire:")                 && base DuckDB de travail (l'index y est attaché)
locale remede = paquet("remede")
locale chemin = sisinon(#systeme.args >= 1, systeme.args[1], nul)
si estnul(chemin)
  chemin = fichier.joindre(systeme.dossierprogramme(), "../dicortho/remede1.4.db")
  si non fichier.existe(chemin) et non estnul(systeme.env("REMEDE_DB"))
    chemin = systeme.env("REMEDE_DB")
  finsi
finsi
locale info = remede.ouvrir(chemin, {progression = @PROGRES})
? "Dictionnaire :", info.mots, "mots"

&& 1. fiche d'un mot (table Lexis+, puis Markdown)
locale f = remede.fiche("été")
? f.mot, f.prononciation, f.nature, #f.definitions, "définition(s)"
? remede.fichemarkdown("orthographe", {exemples = 1})

&& 2. existence, propositions, complétion
? remede.existe("maison"), remede.existe("maisn")
? joindre(remede.suggestions("dictionaire"), ", ")
? joindre(remede.completer("ortho", 8), ", ")

&& 3. vérification d'un texte
locale texte = "Il était une foi un otomobile rouje, aujourdhui comme hier."
pour chaque e dans remede.verifier(texte)
  ? "mot n°" + chaine(e.numero), "« " + e.mot + " »", "position", e.debut, ":", joindre(e.suggestions, ", ")
suivant
? remede.verifierjson(texte)
? remede.verifierispell(texte)
remede.fermer()

procedure PROGRES(message, fraction)
  ? message
retourner
