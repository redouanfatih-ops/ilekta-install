#!/usr/bin/env bash
# Installation d'ILEKTA.AI sur un VPS Ubuntu 24.04 (Hostinger KVM 2). Docker est installé automatiquement s'il manque.
# À lancer connecté en root. Version courte (rien à copier-coller) :
#   curl -fsSL https://raw.githubusercontent.com/redouanfatih-ops/ilekta-install/main/i.sh | bash
# Peut être relancé sans risque : il reprend là où il s'est arrêté.
set -euo pipefail
REPO="git@github.com:redouanfatih-ops/ilekta.git"
DIR="/opt/ilekta"

echo "== ILEKTA.AI : installation =="
if ! command -v docker >/dev/null; then
  echo "Installation de Docker (2 à 3 minutes)…"
  apt-get update -y >/dev/null
  apt-get install -y ca-certificates curl >/dev/null
  curl -fsSL https://get.docker.com | sh >/dev/null
  systemctl enable --now docker >/dev/null
fi
docker compose version >/dev/null 2>&1 || { echo "Docker Compose est introuvable : relancez le script ou contactez le support."; exit 1; }
if ! command -v git >/dev/null; then apt-get update -y >/dev/null && apt-get install -y git >/dev/null; fi

# 1. Clé de lecture du dépôt GitHub privé (clé de déploiement, lecture seule).
if [ ! -f ~/.ssh/ilekta_deploy ]; then
  ssh-keygen -t ed25519 -N "" -f ~/.ssh/ilekta_deploy -C "ilekta-vps" >/dev/null
fi
cat > ~/.ssh/config <<CFG
Host github.com
  IdentityFile ~/.ssh/ilekta_deploy
  StrictHostKeyChecking accept-new
CFG
if ! git ls-remote "$REPO" >/dev/null 2>&1; then
  echo
  echo "=================================================================="
  echo " ÉTAPE GITHUB : ajoutez cette clé dans le dépôt ilekta"
  echo " (Settings > Deploy keys > Add deploy key, « Allow write access » décoché)"
  echo "=================================================================="
  echo
  cat ~/.ssh/ilekta_deploy.pub
  echo
  echo "Le script attend tout seul (vérification toutes les 5 secondes, 20 minutes maximum)…"
  ok=""
  for _ in $(seq 1 240); do
    if git ls-remote "$REPO" >/dev/null 2>&1; then ok=1; break; fi
    sleep 5
  done
  [ -n "$ok" ] || { echo "Accès GitHub toujours refusé. Vérifiez la clé puis relancez la même commande."; exit 1; }
  echo "Accès GitHub OK."
fi

# 2. Code
if [ -d "$DIR/.git" ]; then git -C "$DIR" pull --ff-only; else git clone "$REPO" "$DIR"; fi
cd "$DIR"

# 3. Réglages (.env) : seulement s'il n'existe pas encore.
if [ ! -f .env ]; then
  IP=$(curl -fsS https://api.ipify.org || hostname -I | awk '{print $1}')
  # Lecture au clavier même quand le script arrive par « curl … | bash ».
  read -rp "Nom de domaine [Entrée = ilekta.io] (tapez « ip » pour utiliser l'adresse $IP) : " DOMAIN </dev/tty
  DOMAIN=${DOMAIN:-ilekta.io}
  [ "$DOMAIN" = "ip" ] && DOMAIN=""
  read -rp "Votre e-mail d'administrateur (pour vous connecter en admin) : " ADMIN </dev/tty
  cp .env.example .env
  rnd() { openssl rand -hex 24; }
  if [ -n "$DOMAIN" ]; then URL="https://$DOMAIN"; else URL="http://$IP"; DOMAIN=":80"; fi
  sed -i "s|^APP_URL=.*|APP_URL=$URL|; s|^ADMIN_EMAILS=.*|ADMIN_EMAILS=$ADMIN|; s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(rnd)|; s|^FAL_WEBHOOK_SECRET=.*|FAL_WEBHOOK_SECRET=$(rnd)|; s|^DATABASE_URL=.*|DATABASE_URL=unused-in-docker|" .env
  echo "DOMAIN=$DOMAIN" >> .env
  if [ "$DOMAIN" != ":80" ]; then echo "WWW_DOMAIN=www.$DOMAIN" >> .env; fi
  chmod 600 .env
fi
mkdir -p backups

# 4. Démarrage
docker compose up -d --build
echo
echo "== Terminé. Le site démarre en mode démo sur : $(grep ^APP_URL .env | cut -d= -f2) =="
echo "Pour activer l'IA et les paiements : nano $DIR/.env (FAL_KEY, PADDLE_…, RESEND_API_KEY), puis : bash scripts/update.sh"
