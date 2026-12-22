# Attic

> [English version](README.md)

Une interface macOS native pour votre bibliothèque de jeux rétro.

Indiquez à Attic un dossier de ROM organisé à la manière de Batocera, RetroBat ou ES-DE (un sous-dossier par console) : il construit une bibliothèque navigable avec jaquettes, captures d’écran et descriptions, puis lance vos jeux dans RetroArch ou dans un émulateur autonome.

- **Bibliothèque :** grille de jaquettes, favoris, récemment joués, collections, recherche et panneau de détails où chaque information peut être modifiée à la main.
- **Scraping :** descriptions, dates, genres et illustrations depuis ScreenScraper ou TheGamesDB, pour un jeu, une sélection, une collection ou toute une console. Les `gamelist.xml` et médias ES-DE existants sont repris tels quels.
- **Émulateurs :** installe RetroArch, ses cœurs et les émulateurs autonomes depuis leurs sources officielles, et rassemble tout (BIOS, sauvegardes, états, réglages) dans un seul dossier Emulation facile à sauvegarder ou déplacer.
- **Réglages par console :** apparence de l’image (pixels nets, CRT, écran LCD portable ou shader RetroArch) et comportement (résolution interne, écran large, run-ahead, rembobinage, reprise là où vous avez arrêté).
- **Mode Cabinet :** une vue plein écran pilotée à la manette pour le téléviseur.
- **Manettes :** une seule configuration de boutons appliquée à tous les émulateurs.

Attic ne télécharge jamais de fichiers BIOS ; il vérifie uniquement ceux que vous fournissez.

<p>
  <img src="docs/screenshots/cabinet-shelf.webp" width="49%" alt="Mode Cabinet d’Attic avec le thème Étagère">
  <img src="docs/screenshots/cabinet-unboxed.webp" width="49%" alt="Mode Cabinet d’Attic avec le thème Déballé">
</p>

## Prérequis

macOS 26 ou plus récent.

## Installation

**[Télécharger Attic pour Mac](https://github.com/matguitarist/attic/releases/latest/download/Attic.dmg)**

Ouvrez l’image disque et glissez **Attic** dans **Applications**. Attic est signé et notarié par Apple, et se met à jour automatiquement (Attic › Rechercher des mises à jour…).

## Compiler depuis les sources

Nécessite Xcode 26 et [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
./build.sh --open          # compilation Release dans dist/, puis lancement
cd AtticKit && swift test  # tests unitaires du paquet
```

Le projet Xcode est généré à partir de `project.yml` et n’est pas versionné. Pour des compilations signées, placez votre équipe dans `Config/Signing.local.xcconfig` (voir `Config/Signing.xcconfig`).

## Licence

Attic est libre et open source (licence MIT). Il n’est affilié ni à RetroArch, ni à libretro, ni à ScreenScraper, ni à TheGamesDB.

Les logos de consoles sont de Dan Patrick ([Console Logos Professionally Redrawn](https://archive.org/details/console-logos-professionally-redrawn-plus-official-versions)), non couverts par la licence MIT et jamais destinés à la vente ; voir [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
