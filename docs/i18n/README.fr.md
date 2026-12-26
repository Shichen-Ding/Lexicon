[English](../../README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · **Français** · [Deutsch](README.de.md) · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat est un **dictionnaire anglais libre pour ordinateur qui vous aide à enrichir votre vocabulaire** sous Windows, macOS et Arch Linux (y compris Omarchy). Au fil de vos lectures, enregistrez chaque phrase sous le sens précis du mot, puis entraînez-vous avec vos propres exemples.

Dans « A plane **takes off** from a runway. », un avion décolle. Dans « A career **takes off** after a big break. », une carrière prend son envol. Lexicat classe ces phrases sous deux sens distincts de *take off*. Dans Meaning Match, chaque indice correspond ainsi au sens que vous étudiez.

[Essayer 3 exemples dans le navigateur (en anglais)](https://shichen-ding.github.io/lexicat/#demo) · [Télécharger](#télécharger-lexicat) · [Premiers pas](#enregistrer-votre-première-phrase) · [Exercices](#exercices) · [Synchronisation et sauvegardes](#synchronisation-et-sauvegardes) · [Compilation](#compilation) · [Signaler un problème](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — Le carnet affiche trois exemples pour le premier sens de « take off » et deux pour le second](../../screenshot.png)

## Télécharger Lexicat

Les fichiers disponibles portent encore le nom **Lexicon**. Votre carnet, vos réglages et votre dépôt privé de synchronisation restent en place.

> **Vous passez de la version v0.1.x à une version plus récente ?** Le format de stockage local a changé en 0.2.0. Avant la mise à jour, fermez les fenêtres des anciennes versions, conservez une copie privée de votre profil et ajoutez une étiquette au dernier commit de votre dépôt en ligne. Les versions antérieures à 0.2.0 ne peuvent plus ouvrir le profil après migration. Lisez d’abord les [notes de version et le guide de retour en arrière](../../docs/storage-v2.md).

| Plateforme | Téléchargement | Installation |
| --- | --- | --- |
| Windows x64 | [Archive ZIP pour ordinateur](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | Extrayez toute l’archive et lancez `lexicon.exe`. |
| macOS 14+ · Apple silicon / Intel | [DMG universel v0.2.3](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Glissez Lexicon dans Applications. Cette version expérimentale dispose d’une signature ad hoc, sans notarisation par Apple. Gatekeeper peut bloquer le premier lancement. |
| Arch Linux / Omarchy x86-64 | [Paquet v0.2.5](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.5/lexicon-0.2.5-1-x86_64.pkg.tar.zst) | Dans le dossier de téléchargement, exécutez `sudo pacman -U ./lexicon-0.2.5-1-x86_64.pkg.tar.zst`. |
| Android | [APK expérimental v0.1.10](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | Téléchargez l’APK sur votre appareil et ouvrez-le pour l’installer. |

> **Arch Linux** — Si [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon) est déjà installé, ne l’écrasez pas avec ce paquet. Les deux applications sont distinctes et utilisent `/usr/bin/lexicon`.

Windows et Arch Linux reçoivent les correctifs. Les versions macOS suivent les mises à jour mineures et majeures. Si une ancienne version propose une mise à jour sans DMG, utilisez le lien Mac ci-dessus.

[Notes de version pour ordinateur v0.2.5](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.5) · Consultez la version installée dans **Settings → Updates**.

## Enregistrer votre première phrase

1. Dans **Dictionary**, cherchez *take off* et choisissez le sens qui décrit le décollage d’un avion.
2. Cliquez sur **+** à côté de cette définition, saisissez « The plane took off at dawn. » et choisissez **Save sentence**.
3. Dans **Wordbook**, sélectionnez *take off*. Dépliez **My sentences** pour relire l’exemple. Utilisez **+** pour en ajouter un autre.

Les recherches et suggestions du dictionnaire utilisent des services en ligne. Votre carnet reste sur votre appareil sauf si vous le synchronisez ou l’exportez. Aucun compte d’IA n’est nécessaire pour enregistrer des phrases ou jouer à Meaning Match.

## Exercices

Ouvrez **Practice** pour voir votre prochain objectif. Chaque mot ou expression compte une seule fois, quel que soit le nombre de phrases enregistrées.

| Exercice | Disponibilité | Principe |
| --- | --- | --- |
| Rédaction (Essay Writing) | Dès le départ | Enregistrez vos brouillons, suivez les questions qui guident la rédaction et comparez les versions. |
| Écriture de phrases (Sentence Writing) | 5 mots distincts | Choisissez un mot ou tirez-le au hasard. Écrivez de mémoire, puis consultez l’indice (**Hint**), le sens (**Meaning**) ou les exemples (**Examples**). |
| Association de sens (Meaning Match) | 20 mots distincts | Retrouvez le mot qui correspond à la définition parmi trois mots de votre carnet. |

Une fois Sentence Writing accessible, le compteur repart à **0/15** pour les 15 mots suivants. La pastille **NEW** reste visible jusqu’à la première ouverture de l’exercice.

### Jouer à Meaning Match

Sélectionnez un mot, puis cliquez à nouveau dessus ou appuyez sur **Entrée** pour valider. Vous pouvez changer de choix avant de valider. Chaque ampoule dévoile une phrase pour le choix correspondant. Après votre réponse, relisez les définitions et passez à la suite avec **Next**.

Si vous avez atteint l’objectif sans qu’une question apparaisse, enregistrez des phrases pour au moins trois mots de même nature et de sens différents. Essayez par exemple trois noms comme *apple*, *chair* et *river*.

### Conseils de rédaction

Configurez DeepSeek ou un fournisseur de votre choix dans **Settings → AI Model** pour vérifier vos phrases, obtenir de l’aide à la rédaction et utiliser les autres outils d’IA. Le fournisseur reçoit le texte soumis à l’analyse. Dans Sentence Writing, consultez les suggestions, appliquez ou annulez les corrections et retrouvez vos essais dans **History** ou **My usage**. L’historique des exercices reste sur cet appareil et ne compte pas pour le statut Gold. L’aide à la rédaction est expérimentale. Les estimations de score IELTS servent uniquement à vous entraîner.

## Dictionnaire et carnet

- **Comparer les sources.** Passez de Wiktionary à Free Dictionary, WordNet ou Cambridge. Le crayon permet de réorganiser, masquer ou rétablir les onglets. Pour chaque catégorie grammaticale, les sens associés à vos phrases apparaissent en premier.
- **Explorer une phrase.** L’icône en forme d’étoile près du champ de recherche demande à votre modèle d’IA de repérer les expressions en contexte. La baguette à côté d’une définition permet de la reformuler. Choisissez Precise, Accessible ou Simple dans **Settings → Dictionaries**.
- **Retrouver un mot.** Cherchez par mot, définition, phrase ou étiquette. Triez par date, ordre alphabétique, rareté ou nombre de phrases. Les nouveaux mots portent la pastille **NEW** jusqu’à leur première consultation.
- **Réviser les mots Gold.** Enregistrez cinq phrases pour un mot afin qu’il passe au statut Gold. Sélectionnez **Gold** pour filtrer la liste. En vue compacte, cliquez sur le compteur pour activer ou désactiver le filtre et parcourez la liste avec **←** ou **→**.

### Personnaliser la barre latérale

Déplacez une icône pour changer sa position ou déposez-la sur la corbeille rouge pour masquer le raccourci en conservant vos données. Appuyez sur **Échap** pour annuler le déplacement ou sur **Undo** pour rétablir un raccourci masqué. Retrouvez les raccourcis par défaut dans **Settings → Appearance → Sidebar**.

Dans **Settings → Lab**, activez **Wordmap** et **Notepad**, masqués par défaut. Lab donne aussi accès à **Sentence timeline** pour revoir vos exemples par date et à **Essay guidance** dans Practice.

Les réglages d’apparence permettent aussi de modifier la taille du texte, la couleur d’accentuation et les animations. Lorsque celles-ci sont désactivées, un point sur Practice signale un nouvel exercice. Sous Omarchy, Lexicat peut reprendre la couleur du système et l’arrondi des fenêtres de Hyprland.

Pour revoir la visite interactive, ouvrez **Settings → Developer → Notices** et choisissez **What’s New** pour votre version. Les aperçus destinés aux développeurs peuvent dévoiler des surprises. Passez cette rubrique si vous préférez les découvrir au fil du temps.

### Prononciation sur ordinateur

Dans **Settings → Dictionaries → Pronunciation**, choisissez IPA (alphabet phonétique international, par défaut), Simplified ou Both pour afficher les deux. La transcription simplifiée donne une approximation des sons anglais et marque l’accent principal en majuscules. Les fiches existantes utilisent en priorité la transcription phonétique du dictionnaire en cache. Si la conversion d’un son est incertaine, la transcription d’origine reste visible.

Les prononciations américaines hors ligne viennent de [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690) ([licence](../../src/cmudict/LICENSE)). « US · by word » assemble les prononciations isolées des mots. L’enchaînement des sons ou un autre sens peut modifier la prononciation. Les dictionnaires activés peuvent fournir les lectures manquantes. En cas d’échec, le mot recherché n’est envoyé au fournisseur configuré que si vous cliquez sur **Estimate pronunciation with AI**. Les estimations sont signalées et mises en cache séparément.

## Synchronisation et sauvegardes

Ouvrez **Settings → Data & Sync**. **Cloud sync** relie vos appareils via GitHub. **Local data** permet d’importer, d’exporter ou de restaurer un carnet hors ligne.

### Connexion à GitHub

1. Le ZIP Windows contient GitHub CLI. Sous Arch Linux, installez `github-cli`. Sous macOS, installez GitHub CLI (`gh`).
2. Choisissez **Connect GitHub**, puis **Sign in with GitHub**. Lexicat utilise le compte actif de GitHub CLI ou ouvre la page de connexion dans votre navigateur.
3. Connectez vos autres appareils avec le même compte. Lexicat crée au besoin un dépôt privé nommé `lexicon-notebook`.

Lexicat synchronise le carnet et les recherches récentes au démarrage, après chaque modification du carnet et toutes les minutes tant que l’application reste ouverte. Lancez une vérification immédiate avec **Sync now**. Les modifications hors ligne attendent que GitHub soit joignable. **Disconnect** arrête la synchronisation sur cet appareil et conserve le carnet et la session GitHub CLI.

En cas de conflit sur un mot, choisissez la version à conserver. Si la synchronisation risque de supprimer de nombreux mots ou phrases, **Review removals** affiche les changements de chaque côté. Annulez pour les laisser en attente.

Si Git figure dans le PATH, Lexicat conserve un cache local à historique limité et ne transfère que les différences. Si Git est indisponible ou si la récupération échoue, Lexicat transfère le fichier entier via l’API GitHub. Les recherches récentes sont synchronisées séparément. L’historique des commits du dépôt privé conserve les versions précédentes. Le format JSON compact accepte les carnets jusqu’à 100 MiB. Mettez à jour tous vos appareils avant de synchroniser un carnet de plus de 1 MiB.

### Transférer un carnet manuellement

Choisissez **Export wordbook** sur l’appareil de départ, puis **Import wordbook** sur l’autre pour fusionner les entrées. L’application Android expérimentale v0.1.10 propose Dictionary, Wordbook et Calendar. Dans Wordbook sur mobile, utilisez **Import Wordbook** pour charger le fichier exporté.

### Sauvegardes locales du carnet

Lexicat conserve sur cet appareil jusqu’à 30 instantanés quotidiens et 10 copies de sécurité. Il vérifie le carnet au démarrage et actualise l’instantané après 15 secondes sans modification, après cinq minutes de modifications continues ou à la fermeture normale si des changements restent à sauvegarder. Les données inchangées sont ignorées. Une copie de sécurité précède tout remplacement du carnet, import de modifications, suppression de mots, modification ou suppression de phrases et application de changements depuis GitHub.

Dans **Settings → Data & Sync → Restore backup**, choisissez un instantané ou un ancien export JSON. Sur mobile, utilisez l’icône d’historique du carnet. La restauration fonctionne hors ligne. Elle remplace tout le carnet, conserve le fichier précédent et suspend la synchronisation GitHub. Reconnectez-vous pour fusionner les données en ligne et examiner les conflits. Pour intégrer des entrées au carnet actuel, utilisez **Import wordbook**.

Les instantanés contiennent tous les champs du carnet local, y compris les entrées du dictionnaire seul. Ils excluent le bloc-notes, les exercices, les identifiants et les réglages. Sous Linux, ils se trouvent dans `~/.local/state/lexicon/backups/`. Les fichiers `.json.br` contiennent du JSON compressé avec Brotli, une version de format et une somme de contrôle SHA-256. Ils ne sont pas chiffrés. Gardez une copie sur un autre appareil en cas de panne du disque.

## Raccourcis

Ouvrez **Settings → Shortcuts** pour modifier une touche ou rétablir les valeurs ci-dessous. Dans le carnet, `↑` et `↓` passent au mot précédent ou suivant et actualisent la fiche de définition.

| Touche | Action |
| --- | --- |
| `Enter` | Rechercher ou ouvrir la suggestion en surbrillance |
| `Ctrl+L` / `/` | Placer le curseur dans la barre de recherche |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | Changer de dictionnaire |
| `↑` `↓` | Parcourir les suggestions ou les mots du carnet |
| `Esc` | Fermer les suggestions, effacer la recherche ou quitter le champ |
| `R` | Relancer une recherche qui a échoué |
| `?` | Afficher tous les raccourcis |
| `Q` / `Ctrl+Q` | Quitter |

## Compilation

Sous Arch Linux ou Omarchy, il faut `qmake6`, `make`, un compilateur C++17, Brotli (`brotli`), MessagePack C (`msgpack-c`), Zstandard (`zstd`) et Qt 6 avec Qt Quick Controls. La création du paquet nécessite aussi CMake et les outils de création de paquets Arch. Exécutez ces commandes à la racine du dépôt. La dernière installe l’application et la rend accessible depuis le lanceur.

```sh
bin/build     # build/lexicon
bin/test      # compiler et exécuter les tests hors écran
bin/install   # makepkg -fsi
```

## Guide du code source

Le [guide d’architecture](../../docs/architecture.md) décrit les flux de données, la répartition du stockage et les contrôles de performances.

| Domaine | Fichiers |
| --- | --- |
| Interfaces pour ordinateur et Android | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| Recherches et dictionnaires | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| Carnet et exemples enregistrés | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| Exercices et génération de questions | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| Stockage local, sauvegardes et synchronisation | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

Le carnet local utilise MessagePack compressé avec Zstandard. Le [guide de stockage et de récupération](../../docs/storage-v2.md) décrit la structure des fichiers, la migration et les commandes de récupération hors ligne.

Les mécanismes de suivi des changements de thème et de traduction sur ordinateur dans [theme.cpp](../../src/theme.cpp) et [translator.cpp](../../src/translator.cpp) s’inspirent d’Omacut (MIT, David Heinemeier Hansson).

## Sources des dictionnaires

Les données viennent de [Wiktionary](https://en.wiktionary.org/) via [freedictionaryapi.com](https://freedictionaryapi.com/), de [dictionaryapi.dev](https://dictionaryapi.dev/) et de [WordNet](https://wordnet.princeton.edu/) via [Datamuse API](https://www.datamuse.com/api/). Les définitions de Cambridge passent par [l’API non officielle de Cambridge Dictionary](https://github.com/chenelias/cambridge-dictionary-api), dont la couverture des expressions peut différer de celle du site de Cambridge. Chaque source conserve sa propre licence. Le lien au bas de la fenêtre ouvre la page de la source.

## Licence

[MIT](../../LICENSE).
