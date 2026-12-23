#!/bin/bash
# Run once on YOUR always-on Pi: bash server-setup.sh
set -euo pipefail

sudo apt update
sudo apt install -y git curl nodejs npm
if [ "$(node -p 'parseInt(process.versions.node)')" -lt 20 ]; then
  echo "Node 20 or newer is needed. Use the latest Raspberry Pi OS."; exit 1
fi

read -rsp "Board password (long, no spaces, quotes or #): " PW; echo
[ -n "$PW" ] || { echo "Password can't be empty"; exit 1; }

SRC=$(mktemp -d)
git clone --depth 1 https://github.com/webcooltz/whiteboard "$SRC"
cd "$SRC"
npm ci
npm run build

id whiteboard >/dev/null 2>&1 || sudo useradd --system --no-create-home whiteboard
sudo mkdir -p /opt/whiteboard /var/lib/whiteboard
sudo cp -r dist server package.json /opt/whiteboard/
sudo chown whiteboard: /var/lib/whiteboard
printf 'PORT=8080\nDATA_DIR=/var/lib/whiteboard\nTRUST_PROXY=1\nBOARD_PASSWORD=%s\n' "$PW" |
  sudo install -m 600 /dev/stdin /etc/whiteboard.env
sudo cp deploy/whiteboard.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable whiteboard
sudo systemctl restart whiteboard

curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up                 # open the link it prints and sign in
sudo tailscale funnel --bg 8080   # prints your public https:// address; survives reboots
