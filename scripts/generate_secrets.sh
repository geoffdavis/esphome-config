#!/bin/bash

# This script generates the secrets.yaml file by fetching secrets from 1Password.

# --- Configuration ---
# Replace the placeholders below with the correct 1Password references.
# Format: op://<vault>/<item>/<field>

WIFI_SSID_REF="op://Automation/Network of Things/network name"
WIFI_PASSWORD_REF="op://Automation/Network of Things/wireless network password"  # pragma: allowlist secret
WIFI_DOMAIN_REF="op://Automation/Network of Things/domain name"
API_KEY_REF="op://Automation/ESPHome/api_key"  # pragma: allowlist secret
FALLBACK_PASSWORD_REF="op://Automation/ESPHome/fallback_password"  # pragma: allowlist secret
OTA_PASSWORD_REF="op://Automation/ESPHome/ota_password"  # pragma: allowlist secret

# --- Fetch Secrets ---
WIFI_SSID=$(op read "$WIFI_SSID_REF")
WIFI_PASSWORD=$(op read "$WIFI_PASSWORD_REF")
WIFI_DOMAIN=$(op read "$WIFI_DOMAIN_REF")
# ESPHome wants the domain with a leading dot; add it if 1Password has none.
[[ "$WIFI_DOMAIN" == .* ]] || WIFI_DOMAIN=".$WIFI_DOMAIN"
API_KEY=$(op read "$API_KEY_REF")
FALLBACK_PASSWORD=$(op read "$FALLBACK_PASSWORD_REF")
OTA_PASSWORD=$(op read "$OTA_PASSWORD_REF")

# --- Generate secrets.yaml ---
cat > secrets.yaml << EOL
# ESPhome secrets file
# This file is auto-generated. DO NOT EDIT MANUALLY.

# wifi credentials
wifi_ssid: "${WIFI_SSID}"
wifi_password: "${WIFI_PASSWORD}"
wifi_domain: "${WIFI_DOMAIN}"

# API key
api_key: "${API_KEY}"

# Fallback hotspot password
fallback_password: "${FALLBACK_PASSWORD}"

# OTA password
ota_password: "${OTA_PASSWORD}"
EOL

echo "secrets.yaml generated successfully."
