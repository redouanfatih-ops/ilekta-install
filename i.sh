#!/usr/bin/env bash
# ILEKTA.AI : installation en une ligne sur un VPS Ubuntu 24.04, connecté en root :
#   curl -fsSL https://raw.githubusercontent.com/redouanfatih-ops/ilekta-install/main/i.sh | bash
# Ce dépôt public ne contient que le script d'installation : aucun code, aucun secret.
set -euo pipefail
curl -fsSL https://raw.githubusercontent.com/redouanfatih-ops/ilekta-install/main/install.sh -o /root/install-vps.sh
bash /root/install-vps.sh </dev/tty
