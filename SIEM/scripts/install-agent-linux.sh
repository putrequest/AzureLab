#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: Run this script as root (sudo)." >&2
  exit 1
fi

MANAGER_IP="${1:-}"
AGENT_NAME="${2:-$(hostname)}"
AGENT_GROUP="${3:-default}"
WAZUH_VERSION="4.9.2-1"

if [[ -z "${MANAGER_IP}" ]]; then
  echo "Usage: sudo $0 <MANAGER_IP> [AGENT_NAME] [AGENT_GROUP]" >&2
  exit 1
fi

echo "[1/4] Checking connectivity to Wazuh Manager (${MANAGER_IP}:1514, 1515)..."
for port in 1514 1515; do
  if ! timeout 5 bash -c "cat < /dev/null > /dev/tcp/${MANAGER_IP}/${port}" 2>/dev/null; then
    echo "Error: Cannot connect to ${MANAGER_IP}:${port}" >&2
    exit 1
  fi
done

echo "[2/4] Adding Wazuh APT repository..."
apt-get update -qq
apt-get install -y -qq curl gnupg apt-transport-https

curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | \
  gpg --dearmor --yes -o /usr/share/keyrings/wazuh.gpg
chmod 644 /usr/share/keyrings/wazuh.gpg

echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" | \
  tee /etc/apt/sources.list.d/wazuh.list > /dev/null

echo "[3/4] Installing Wazuh Agent (${WAZUH_VERSION})..."
apt-get update -qq
WAZUH_MANAGER="${MANAGER_IP}" \
WAZUH_REGISTRATION_SERVER="${MANAGER_IP}" \
WAZUH_AGENT_NAME="${AGENT_NAME}" \
WAZUH_AGENT_GROUP="${AGENT_GROUP}" \
  apt-get install -y "wazuh-agent=${WAZUH_VERSION}"

echo "[4/4] Enabling and starting wazuh-agent service..."
systemctl daemon-reload
systemctl enable wazuh-agent
systemctl restart wazuh-agent
systemctl is-active --quiet wazuh-agent

echo "Linux endpoint configuration completed (Agent: ${AGENT_NAME}, Manager: ${MANAGER_IP})."