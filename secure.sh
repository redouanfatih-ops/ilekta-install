#!/usr/bin/env bash
# Sécurise le VPS ILEKTA (à lancer une fois, en root, après l'installation). Peut être relancé sans risque.
#   - Pare-feu : seuls SSH (22), HTTP (80) et HTTPS (443) sont ouverts ; la base de données reste invisible d'Internet.
#   - Fail2ban : bannit 1 h une adresse après 5 mauvais mots de passe SSH en 10 minutes.
#   - Mises à jour de sécurité Ubuntu installées automatiquement chaque nuit.
#   - SSH durci : 4 essais par connexion, pas de connexion sans mot de passe, pas de redirections inutiles.
#   - Met ILEKTA à jour (protections web, redirection www) puis redémarre le serveur si Ubuntu le demande.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "À lancer en root."; exit 1; }
export DEBIAN_FRONTEND=noninteractive
DIR="/opt/ilekta"

echo "== ILEKTA : sécurisation du serveur =="
echo "1/5 Paquets de sécurité…"
apt-get update -y >/dev/null
apt-get install -y ufw fail2ban unattended-upgrades >/dev/null

echo "2/5 Pare-feu…"
ufw default deny incoming >/dev/null
ufw default allow outgoing >/dev/null
ufw allow 22/tcp >/dev/null
ufw allow 80/tcp >/dev/null
ufw allow 443/tcp >/dev/null
ufw allow 443/udp >/dev/null # HTTP/3
ufw --force enable >/dev/null

echo "3/5 Protection contre les essais de mots de passe (fail2ban)…"
cat > /etc/fail2ban/jail.d/ilekta.local <<'CFG'
[sshd]
enabled = true
maxretry = 5
findtime = 10m
bantime = 1h
CFG
systemctl enable --now fail2ban >/dev/null 2>&1
systemctl restart fail2ban

echo "4/5 Mises à jour de sécurité automatiques et SSH…"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'CFG'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
CFG
cat > /etc/ssh/sshd_config.d/90-ilekta.conf <<'CFG'
MaxAuthTries 4
LoginGraceTime 30
PermitEmptyPasswords no
X11Forwarding no
AllowAgentForwarding no
CFG
if sshd -t; then systemctl reload ssh 2>/dev/null || systemctl reload sshd; else rm -f /etc/ssh/sshd_config.d/90-ilekta.conf; echo "(réglage SSH ignoré)"; fi

echo "5/5 Mise à jour d'ILEKTA (protections web, www)…"
if [ -d "$DIR/.git" ]; then
  cd "$DIR"
  if [ -f .env ] && ! grep -q '^WWW_DOMAIN=' .env; then
    D=$(grep '^DOMAIN=' .env | cut -d= -f2)
    if [ -n "$D" ] && [ "$D" != ":80" ]; then echo "WWW_DOMAIN=www.$D" >> .env; fi
  fi
  chmod 600 .env 2>/dev/null || true
  git pull --ff-only
  docker compose up -d --build
fi

echo
echo "== Sécurisation terminée =="
ufw status | sed -n '1,12p'
if [ -f /var/run/reboot-required ]; then
  echo
  echo "Ubuntu demande un redémarrage : il aura lieu dans 1 minute (le site redémarre tout seul, ~2 min de coupure)."
  shutdown -r +1 "Redémarrage de sécurité ILEKTA" >/dev/null 2>&1 || true
fi
