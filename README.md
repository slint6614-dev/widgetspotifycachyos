# Pochette Spotify

Widget de bureau pour KDE Plasma 6 : la pochette de l'album en cours sur Spotify, avec les commandes au survol.

![À gauche au repos, à droite au survol](apercu.png)

- **Au repos :** uniquement la pochette, dans la plus grande taille disponible (jusqu'à 2000 × 2000).
- **Au survol :** titre, artiste, aléatoire, précédent, lecture-pause, suivant, boucle et volume apparaissent en fondu.
- **Molette sur la pochette :** règle le volume de Spotify par pas de 5 %.
- **Spotify uniquement :** les autres lecteurs (Firefox, YouTube…) sont ignorés.
- **Spotify fermé :** le widget est invisible, sauf en mode édition de Plasma.

## Installer

```bash
git clone https://github.com/slint6614-dev/widgetspotifycachyos.git
```

```bash
kpackagetool6 -t Plasma/Applet -i widgetspotifycachyos/pochette-spotify
```

Ensuite : clic droit sur le bureau, « Ajouter ou gérer des composants graphiques… », puis glisser « Pochette Spotify » sur le bureau.

## Mettre à jour

```bash
git -C widgetspotifycachyos pull
```

```bash
kpackagetool6 -t Plasma/Applet -u widgetspotifycachyos/pochette-spotify
```

Plasma garde l'ancienne version en mémoire. Pour voir la nouvelle, rouvrir la session ou relancer Plasma :

```bash
systemctl --user restart plasma-plasmashell.service
```

## Désinstaller

Supprimer le widget du bureau en mode édition, puis :

```bash
kpackagetool6 -t Plasma/Applet -r pochette-spotify
```

## Bon à savoir

- Testé sur Plasma 6.6.7 avec un lecteur Spotify simulé.
- Le widget utilise des modules privés de Plasma (`org.kde.plasma.private.mpris` et `org.kde.plasma.private.volume`) : une mise à jour de Plasma peut demander une adaptation.
- Si Spotify ignore le réglage du volume, le widget règle son flux audio PipeWire/PulseAudio, jamais le volume général.
