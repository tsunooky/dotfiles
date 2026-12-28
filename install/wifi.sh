#!/bin/bash
set -euo pipefail

echo "Using iwd as the NetworkManager Wi-Fi backend..."
sudo mkdir -p /etc/NetworkManager/conf.d
printf '[device]\nwifi.backend=iwd\n' | sudo tee /etc/NetworkManager/conf.d/wifi-backend.conf > /dev/null
