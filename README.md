# Salade de Courses

Un jeu de course de karts en 3D où les pilotes sont des fruits.
Projet de famille, fait avec le moteur de jeu [Godot](https://godotengine.org) : on apprend à fabriquer un jeu en le modifiant.

## Jouer

Dans le navigateur, sans rien installer : <https://mariusortiz.github.io/salade-de-courses/>

Pour modifier le jeu, il faut Godot :

1. Installer Godot 4.7 ou plus récent (gratuit) : <https://godotengine.org/download>
2. Ouvrir Godot, cliquer sur « Importer », choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur F5 (ou le bouton ▶ en haut à droite).

| Action | 1 joueur | À deux : joueur 1 | À deux : joueur 2 | Manette |
| --- | --- | --- | --- | --- |
| Conduire | flèches ou Z Q S D | flèches | Z Q S D | stick, A accélérer, B freiner |
| Sauter, et déraper si on la tient en tournant | Espace (ou K) | K | Espace | LB sauter, RB déraper |
| Utiliser l'objet, sinon tirer un pépin | C (ou L, ou Entrée) | L | C | Y objet, X pépin |
| Lâcher le boost | V (ou M) | M | V | gâchette gauche |

Au clavier, il n'y a que trois touches d'action, côte à côte : Espace, C, V pour la main gauche
(ou K, L, M pour la main droite). Dans le menu, le réglage « Accélérer : tout seul » fait avancer
le kart sans tenir la flèche du haut (la flèche du bas freine toujours) : pratique pour les plus petits.

Sur une tablette (un iPad), des boutons apparaissent sur l'écran pendant la course : une flèche
dans chaque coin du bas, « Saut » juste au-dessus de chacune (pour déraper : on tourne avec un
pouce, on tient « Saut » avec l'autre), puis « Objet » et « Frein » à gauche, « Boost » à droite.
Le kart accélère tout seul. Le
bouton « Menu », en haut, arrête la course (au clavier : Échap). Cela marche à un joueur, en kart
et en avion ; pas encore en skate. Pour jouer en plein écran : dans Safari, « Partager » puis
« Sur l'écran d'accueil ».

- Déraper : tenir le bouton en tournant. Le kart se met en travers et des étincelles apparaissent.
  Quand elles deviennent jaunes puis roses, relâcher donne un turbo.
- Les cagettes sur la route donnent un bonus au hasard : des pépins à tirer (un kart touché fait
  un tête-à-queue), un turbo, un bouclier, du jus à verser derrière soi pour ralentir les autres,
  une bogue de châtaigne à poser (tête-à-queue pour le premier qui roule dessus), un citron (une
  giclée dans les yeux de tous les autres : ils y voient jaune et ralentissent) ou un piment (un
  très gros turbo de trois secondes, pendant lequel rien n'arrête le kart). Les pépins se tirent tout de suite ; les objets se gardent
  en réserve.
- En haut à gauche, la mini-carte montre le circuit et un point par kart. Si on roule à l'envers,
  « Demi-tour ! » clignote à l'écran.
- En bas du menu : le bouton « Les touches » dessine le clavier avec les touches du jeu en couleur,
  et le réglage « Niveau » (facile, normal, difficile) change la vitesse des ordinateurs et des
  boss, et le nombre d'obstacles. En facile, les ordinateurs n'utilisent pas leurs bonus.
- À l'arrivée, les trois premiers montent sur le podium sous les confettis.
- Sauter permet de passer au-dessus d'une flaque de jus ou d'un pépin.
- La jauge de boost, en bas à droite de l'écran, se remplit quand on joue bien : en dérapant, en
  restant en l'air (un saut, un tremplin), en ramassant une cagette, en touchant un adversaire avec
  un pépin. Tant qu'on tient le bouton du boost, le kart est en turbo et la jauge se vide. On peut
  la garder pour le bon moment : une ligne droite, ou le dernier virage. Ses réglages sont dans
  `donnees/reglages.gd` (lignes `BOOST_...`).

### Le mode Avions

Dans le menu, « Mode : Avions » transforme chaque véhicule en avion. La course se fait dans les airs,
au-dessus du même circuit : il faut traverser les anneaux dans l'ordre. Le prochain est entouré de jaune.
Un anneau orange donne un turbo, et certains portent des cagettes à bonus.

- L'avion avance tout seul. Gauche et droite pour tourner. Comme avec un vrai manche, Haut fait piquer
  et Bas fait monter (ça s'inverse avec `AVION_HAUT_MONTE` dans `donnees/reglages.gd`).
- Le bouton du dérapage sert de frein. Tirer un pépin et utiliser l'objet marchent comme en kart
  (le jus devient un nuage qui ralentit ceux qui le traversent).
- Si on passe à côté d'un anneau, on est reposé juste devant lui.

### Les obstacles et le défi du jour

Les obstacles sont entourés d'un cercle rouge : un tonneau à la campagne, un oursin dans l'aquarium,
un glaçon dans le frigo... Les toucher fait faire un tête-à-queue. Il y en a quatre sortes : ceux qui
ne bougent pas, ceux qui traversent la route, ceux qui rebondissent (on passe dessous quand ils sont
en l'air) et ceux qui roulent le long de la route. En avion, ils flottent entre les anneaux.

Chaque jour, le menu propose un défi : un circuit, un mode et une règle spéciale tirés au sort
(le même pour tout le monde ce jour-là). On gagne une étoile en finissant, deux sur le podium,
trois en gagnant. Les étoiles sont gardées sur l'appareil, et le menu compte les jours de suite.

Chaque circuit a aussi trois défis à lui, à réussir quand on veut (onglet « Du circuit ») : battre un
chrono, finir sans toucher d'obstacle, toucher des adversaires avec ses pépins, réussir en avion...

### Les épreuves

Le menu propose plusieurs façons de jouer :

- **Histoire** : un chapitre par circuit, avec un boss à battre à la fin (voir plus bas).
- **Course** : le premier arrivé gagne.
- **Coupe** : trois courses à la suite contre les mêmes pilotes (voir plus bas).
- **Élimination** : à la fin de chaque tour, le dernier est éliminé. Le dernier en piste gagne.
- **Contre-la-montre** : seul sur la piste, contre son record et le fantôme de sa meilleure course.
- **Chasse aux graines** : deux minutes pour ramasser le plus de graines. Un pépin reçu en fait perdre deux.
- **Patate chaude** : un pilote porte une patate qui va éclater. Il la refile en touchant un autre kart
  ou en le touchant avec un pépin. Celui qui l'a quand elle éclate est éliminé.

La chasse aux graines et la patate chaude se jouent en kart seulement. Les noms et les règles sont dans
`donnees/modes.gd`, les durées dans `donnees/reglages.gd`.

### L'histoire et les boss

Le Grand Mixeur veut transformer tous les fruits en smoothie, et ses lieutenants gardent les circuits.
L'épreuve **Histoire** a neuf chapitres, un par circuit. Chaque chapitre se joue en deux temps :

1. **La course** (2 tours) : il faut finir dans les trois premiers.
2. **Le duel** : seul contre le boss du circuit, sur 3 tours. On gagne en vidant sa barre de vie avec
   des pépins (il est alors K.-O.), ou en passant la ligne avant lui. Chaque pépin qui le touche lui
   fait faire un tête-à-queue. Si on perd, on peut réessayer le duel tout de suite.

Chaque boss a ses attaques : Gros Ver verse de la bave, Sergent Guêpe tire ses dards, Astro-Navet fait
tomber des météores, Yéti Givré lâche des pièges, Poulpe Encre crache de l'encre sur l'écran, Baron
Glaçon envoie une onde de choc par-dessus laquelle il faut sauter... Un boss battu ouvre le chapitre
suivant et donne 150 graines (500 de plus pour le dernier). Les boss, leur vie, leur vitesse et leurs
attaques s'écrivent dans `donnees/histoire.gd` ; leur apparence est fabriquée dans `jeu/boss.gd`.

### La météo

À chaque course, le temps est tiré au hasard parmi ceux du circuit : soleil, coucher de soleil, pluie,
orage, neige ou brouillard. Sous la pluie et la neige, ça glisse ; sous la neige, le sol et les sapins
sont blancs ; pendant un orage, il y a des éclairs. Dans le menu, la ligne « Météo » du circuit permet
de choisir son temps (dans un défi, une coupe ou l'histoire, il est toujours tiré au hasard).
Les temps s'écrivent dans `donnees/meteo.gd`, et la liste de ceux de chaque décor dans `jeu/decor.gd`
(ligne `meteos`). Un circuit peut avoir sa propre liste : ajouter `"meteos": ["neige", "brume"]`
dans `donnees/circuits.gd`.

### Les coupes

L'épreuve **Coupe** enchaîne trois courses contre les mêmes pilotes. À chaque course, on gagne des
points selon sa place (10, 7, 5, 3, 2, 1), et à la fin on additionne tout. Monter sur le podium donne
un trophée (or, argent ou bronze), des graines, et un cadeau la première fois. Les trophées se gagnent
en kart et en avion, et se jouent seul ou à deux.

- **Coupe Cerise** : le pilote Melon.
- **Coupe Citron** : le sac de pépins, pour démarrer chaque course avec 5 pépins.
- **Coupe Ananas** : les skins (de nouvelles couleurs pour son pilote, à choisir dans le menu),
  et l'ouverture de la coupe secrète.
- **Coupe Bleue** (secrète) : les pépins dorés, plus rapides, qui traversent les boucliers.

Les coupes, leurs circuits, leurs cadeaux et les skins sont dans `donnees/coupes.gd`. Un pilote ou un
véhicule qui est un cadeau porte le nom de sa coupe (clé `coupe`) : on ne peut pas le choisir avant de
l'avoir gagné.

### Le mode Skate

Dans le menu, le mode **Skate** emmène un ou deux joueurs dans le skatepark des fruits. On n'y fait
pas la course : on a deux minutes pour marquer le plus de points en faisant des figures.

- **Toupie** : en l'air, gauche ou droite pour tourner sur soi-même.
- **Salto** : en l'air, haut ou bas.
- **Tonneau** et **Attrapé** : en l'air, avec leurs boutons.
- **Glissade** : retomber sur une barre.
- **Grand saut** : monter très haut, par exemple sur les rampes du tour.

Tout ce qu'on enchaîne sans retoucher le sol forme un combo : les points sont multipliés par le
nombre de figures. Il faut finir ses figures avant de retomber, sinon c'est la chute et le combo est
perdu. Le skatepark (rampes, tremplins, bosses, barres), les figures et leurs points s'écrivent dans
`donnees/skate.gd`.

### Les raccourcis

Sur sept circuits, la route fait un détour et un passage étroit coupe tout droit : un panneau
« RACCOURCI » le signale, et il est en pointillé sur le plan du menu. Il fait gagner du temps, mais un
obstacle va et vient au milieu. Les raccourcis s'écrivent dans `donnees/circuits.gd`.

Il y a aussi des **passages secrets**, sur tous les circuits sauf La Comète. Aucun panneau ne les
montre et ils ne sont pas sur le plan : ils sont cachés derrière une fausse barrière, un tout petit
peu plus foncée que les autres, qu'on traverse. Dedans, une cagette à bonus attend celui qui l'a
trouvé. Ils s'écrivent au même endroit, à la ligne `secrets`.

### Le magasin

On gagne des graines en finissant une course (50 pour le premier, 30 pour le deuxième, 20 pour le
troisième, 10 pour les autres), en réussissant un défi de circuit (100) et en gagnant des étoiles au
défi du jour (30 par étoile). Le bouton « Magasin » du menu ouvre deux rayons, les voitures et les
avions (kart, buggy, bolide, tracteur, cagette, et quatre deux-roues : moto, scooter, moto tout-terrain, moto de course). Au début, on a le kart, la moto et leurs avions ; les autres s'achètent. Les prix sont dans
`donnees/vehicules.gd`, les gains dans `donnees/reglages.gd`.

Le troisième rayon, « Pilotes », vend quatre pilotes très chers, mythiques ou légendaires :
**Lilicorne** le litchi licorne (2 000 graines), **Draco** le fruit du dragon (3 000), **Braise**
l'orange phénix (4 000) et **Midas** la pomme d'or (5 000). Chacun laisse une traînée d'étincelles
à ses couleurs et il est un peu plus fort que les autres. Il faut jouer longtemps, et battre les
boss, pour se les offrir. Les ordinateurs ne les prennent jamais. Les prix sont dans
`donnees/pilotes.gd` (ligne `prix`).

Si le kart sort de la piste, il y est reposé au bout de deux secondes.

Le quatrième rayon, « Chapeaux », vend sept chapeaux (casquette, bonnet, haut-de-forme, oreilles
de lapin, pirate, sorcier, viking), de 150 à 600 graines. Ils ne changent rien à la conduite. On
choisit celui qu'on porte dans le menu, sous son pilote. La liste est dans `donnees/chapeaux.gd`.

### Le circuit à débloquer

Le dixième circuit, **Le Volcan**, est fermé au début : il faut battre trois boss de l'histoire
pour l'ouvrir. C'est la ligne `"boss": 3` de sa fiche, dans `donnees/circuits.gd` : on peut
l'enlever pour l'ouvrir tout de suite, ou en ajouter une à un autre circuit.

## Modifier le jeu

Neuf fichiers sont faits pour être changés. Chacun commence par son mode d'emploi.

| Fichier | Ce qu'on y change |
| --- | --- |
| `donnees/skate.gd` | Le mode Skate : la durée, les figures et leurs points, et tout ce qu'on pose dans le skatepark |
| `donnees/circuits.gd` | Les circuits : la liste des points par où passe la route (avec leur hauteur), les turbos, les tremplins, les cagettes à bonus, les obstacles, les raccourcis, les passages secrets, la musique |
| `donnees/pilotes.gd` | Les fruits : nom, forme, motif de la peau, couleurs, vitesse, accélération, maniabilité, modèle 3D |
| `donnees/vehicules.gd` | Les véhicules : nom, forme, et ce qu'ils ajoutent ou enlèvent en vitesse, accélération, maniabilité |
| `donnees/modes.gd` | Les épreuves : leur nom et leur règle |
| `donnees/histoire.gd` | L'histoire : les chapitres, les boss (vie, vitesse, attaques, ce qu'ils disent), les graines gagnées |
| `donnees/meteo.gd` | Les temps qu'il peut faire : le ciel, la lumière, le brouillard, ce qui tombe, si ça glisse |
| `donnees/defis.gd` | Les règles spéciales des défis du jour, et les défis des circuits |
| `donnees/reglages.gd` | Le titre, la gravité, l'adhérence, le turbo, le saut, les bonus, le volume de la musique, le niveau des ordinateurs, le nombre de karts, les nombres de tours proposés, le décor, les couleurs |

Le reste du code est dans `jeu/` :

- `piste.gd` construit la route, les barrières, les cagettes, le terrain et ses collines à partir des points du circuit, règle le ciel et la lumière selon la météo, et dessine les textures ;
- `modeles.gd` pose les modèles 3D du dossier `modeles/` (arbres, rochers, légumes, poissons) ;
- `boss.gd` fabrique les boss de l'histoire, et `duel.gd` gère leurs attaques et leur barre de vie ;
- `histoire.gd` garde l'avancée dans l'histoire ;
- `kart.gd` gère la conduite (une boule qui roule sur la piste, avec le fruit posé dessus) ;
- `decor.gd` contient les décors (campagne, espace, montagne, grotte, pizza, aquarium, frigo, potager) : leurs couleurs, leur lumière, et les objets posés autour de la route ;
- `avion.gd` gère le vol dans le mode Avions (c'est un kart qui vole : il garde les bonus du kart) ;
- `fruit.gd` dessine le fruit (avec ses bras et ses jambes) et son véhicule ;
- `course.gd` gère le départ, les touches, les bonus, les écrans des joueurs et le classement ;
- `magasin.gd` tient le porte-monnaie et le garage ;
- `defi.gd` tire au sort le défi du jour et garde les étoiles ;
- `main.gd` gère l'écran titre, le menu (avec l'aperçu du pilote et le plan du circuit), le classement et la musique. Les couleurs des menus sont tout en haut du fichier ;
- `polices.gd` charge les polices du dossier `polices/` : Lilita One pour les titres, Fredoka pour les textes (toutes les deux libres, licence OFL).

## Ajouter un circuit ou un décor

Pour un nouveau circuit, copier un circuit dans `donnees/circuits.gd`, changer son nom et ses points,
et choisir son `decor`. Pour un nouveau décor, ouvrir `jeu/decor.gd` : ajouter une ambiance dans
`AMBIANCES` (les couleurs, la lumière, la gravité, l'adhérence) et une fonction du même nom qui pose
les objets. Le plus simple est de copier un décor existant et de le transformer.

## Utiliser des modèles 3D

Le décor (arbres, rochers, buissons, herbes, légumes géants, poissons) utilise des modèles 3D libres
rangés dans `modeles/`. Pour en ajouter un : déposer le fichier `.glb` dans un sous-dossier, puis
l'appeler par son nom dans `jeu/decor.gd`, par exemple `"nature/PineTree_1"` (voir `_arbres` ou
`_rochers`, qui montrent comment en poser beaucoup d'un coup).

Le kart et le bolide sont aussi des modèles (dossier `modeles/vehicules/`) : le jeu enlève leur petit
pilote, assoit le fruit à sa place, fait tourner leurs roues et les teinte à la couleur du pilote.
Pour passer un autre véhicule en modèle, ajouter une ligne dans `MODELES`, en haut de `jeu/fruit.gd`.

Les fruits, les autres véhicules, les avions et les boss sont assemblés à partir de formes simples (boules, tubes, boîtes). Pour remplacer un fruit par un modèle :

1. Trouver un modèle gratuit au format `.glb`. Bonnes adresses, sous licence CC0 (libre, sans obligation) :
   [Kenney](https://kenney.nl/assets), [Quaternius](https://quaternius.com), [Poly Pizza](https://poly.pizza)
   (sur Poly Pizza, vérifier la licence de chaque modèle).
2. Le déposer dans le dossier `modeles/`, par exemple `modeles/pomme.glb`. Godot l'importe tout seul.
3. Dans `donnees/pilotes.gd`, remplacer `"modele": ""` par `"modele": "res://modeles/pomme.glb"`.
4. Régler `modele_taille` si le modèle est trop grand ou trop petit, et `modele_rotation`
   (90, 180, 270) s'il roule de travers.

Noter dans `modeles/CREDITS.md` d'où vient chaque modèle et sa licence.

## Les bruitages

Il n'y a aucun fichier de bruitage : le moteur, le dérapage, le turbo, les pépins, les cagettes,
le compte à rebours... sont fabriqués par le jeu, dans `jeu/sons.gd`, à partir de notes et de
souffle. Chaque bruit est une petite recette de deux ou trois lignes, qu'on peut changer (plus
aigu, plus long...). Le volume se règle avec `VOLUME_SONS` dans `donnees/reglages.gd` (0 = aucun bruitage).

## Changer la musique

Les musiques sont dans le dossier `musique/` (format `.mp3` ou `.ogg`). Chaque circuit a la sienne. Celle du menu et celle de
l'arrivée se choisissent dans `donnees/reglages.gd`, celle de chaque circuit dans `donnees/circuits.gd`.
Comme le dépôt est public, on n'y met que de la musique sous licence CC0, et on note sa provenance
dans `musique/CREDITS.md`. Les musiques de Pixabay ne conviennent pas : leur licence interdit de les
redistribuer telles quelles.

## Vérifier que tout marche

Faire courir les ordinateurs seuls sur tous les circuits, sans ouvrir de fenêtre :

```
godot --headless --path . --fixed-fps 60 -- --simulation
```

Chaque kart doit arriver. « Retours en piste » compte les fois où un kart est sorti de la route.

Pour voir tous les pilotes de face dans une image : `godot --path . -- --galerie=/chemin/image.png`.
Ajouter `--avions` juste après `--` pour faire la même chose dans le mode Avions.
Pour voir tous les boss : `godot --path . -- --galerie-boss=/chemin/image.png`.
Pour photographier l'écran titre ou le menu : `--titre=/chemin/image.png`, `--menu=/chemin/image.png`.

Faire jouer un duel par l'ordinateur (ici contre le boss du chapitre 3, les chapitres se comptent à partir de 0) :

```
godot --headless --path . --fixed-fps 60 -- --histoire=2 --essai-duel
```

Pour photographier un circuit par un temps donné : `godot --path . -- --circuit=3 --meteo=neige --capture=/chemin/image.png`.

## Mettre en ligne

```
./publier.sh
```

Le script exporte le jeu pour le navigateur et l'envoie sur GitHub Pages (branche `gh-pages`).
Il faut avoir installé une fois les modèles d'export Web de Godot (Éditeur > Gérer les modèles d'export).

## Idées pour la suite

Un éditeur de circuit à la souris, un cri pour chaque boss, un chrono du meilleur tour, des
chapeaux en skate, un chapitre d'histoire pour le Volcan, de nouveaux décors.

## Règles du projet

- Le jeu est original : on s'inspire d'un genre, on ne recopie pas les personnages, objets,
  circuits ou musiques d'un jeu existant.
- Le dépôt est public : pas de prénoms, de photos, de voix ni d'informations personnelles.
- On n'ajoute que des ressources dont la licence le permet (CC0 de préférence).
