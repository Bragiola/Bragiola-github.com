# Cristaux Célestes — jeu Roblox

Un parcours d'obstacles (« obby ») suspendu dans le ciel : 12 étapes, des cristaux à ramasser, de la lave, des ascenseurs, des tourniquets et une arrivée dorée.

## Contenu du jeu

- **4 types d'obstacles** qui alternent : sauts sur petites plateformes, bandes de lave, ascenseurs mobiles, tourniquet de lave (qui accélère au fil des étapes).
- **Points de contrôle** numérotés : on réapparaît au dernier atteint ; tomber dans le vide ramène au point de contrôle.
- **Cristaux** lumineux qui tournent sur eux-mêmes et réapparaissent après 8 s.
- **Arrivée** : +50 cristaux, +1 victoire, puis nouvelle course.
- **Classement** (Cristaux, Etape, Victoires) et **sauvegarde** automatique (DataStore).
- **Interface** : compteur de cristaux, étape en cours, messages à l'écran.

Toute la carte est générée par script : il n'y a rien à construire à la main.

## Fichiers

| Fichier | Type de script | Emplacement dans Roblox Studio |
|---|---|---|
| `src/shared/Config.luau` | ModuleScript `Config` | `ReplicatedStorage` → dossier `Shared` |
| `src/server/MapBuilder.luau` | ModuleScript `MapBuilder` | `ServerScriptService` → dossier `Server` |
| `src/server/Main.server.luau` | Script `Main` | `ServerScriptService` → dossier `Server` |
| `src/client/HUD.client.luau` | LocalScript `HUD` | `StarterPlayer` → `StarterPlayerScripts` |

## Installation rapide

Ouvre `CristauxCelestes.rbxlx` dans Roblox Studio (**File → Open from File**), puis appuie sur **Play**.
Après une modification dans `src/`, régénère ce fichier avec `python3 build_place.py`.

## Installation sans outil (copier-coller dans Studio)

1. Ouvre Roblox Studio et crée une expérience **Baseplate** (ou Classic Baseplate).
2. Dans `ReplicatedStorage`, crée un **Folder** nommé `Shared`, puis dedans un **ModuleScript** nommé `Config` ; colle le contenu de `Config.luau`.
3. Dans `ServerScriptService`, crée un **Folder** nommé `Server`, puis dedans :
   - un **ModuleScript** nommé `MapBuilder` (contenu de `MapBuilder.luau`) ;
   - un **Script** nommé `Main` (contenu de `Main.server.luau`).
4. Dans `StarterPlayer` → `StarterPlayerScripts`, crée un **LocalScript** nommé `HUD` (contenu de `HUD.client.luau`).
5. Supprime la `SpawnLocation` d'origine du Baseplate (sinon les joueurs apparaissent au sol avant d'être téléportés).
6. Appuie sur **Play**.

Les noms (`Shared`, `Config`, `Server`, `MapBuilder`) doivent être exactement ceux-là, car les scripts les cherchent par leur nom.

## Installation avec Rojo

```bash
rojo serve
```

Puis, dans Studio, connecte le plugin Rojo. Le fichier `default.project.json` place chaque script au bon endroit.

## Sauvegarde

Pour que la progression soit sauvegardée, publie le jeu puis active **Game Settings → Security → Enable Studio Access to API Services**. Sans cela, le jeu fonctionne normalement mais ne sauvegarde pas (un avertissement s'affiche dans la sortie).

## Régler la difficulté

Tout se règle dans `Config.luau` : nombre d'étapes, valeur des cristaux, temps de réapparition, bonus d'arrivée, couleurs.
