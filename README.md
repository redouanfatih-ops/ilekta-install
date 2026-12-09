# ILEKTA.AI : installation

Sur un VPS Ubuntu 24.04, connecté en `root`, tapez :

```
curl -fsSL https://raw.githubusercontent.com/redouanfatih-ops/ilekta-install/main/i.sh | bash
```

Le script installe Docker, télécharge ILEKTA (dépôt privé, via une clé de lecture seule à ajouter dans GitHub), crée les réglages et démarre le site. Il peut être relancé sans risque.

Ce dépôt ne contient aucun code de l'application ni aucun secret.

## Sécuriser le serveur (après l'installation)

```
curl -fsSL https://raw.githubusercontent.com/redouanfatih-ops/ilekta-install/main/secure.sh -o s.sh
bash s.sh
```
