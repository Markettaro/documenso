#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Distribuisce/aggiorna la configurazione base versionata su un dispositivo
# Home Assistant Supervised (Debian). Eseguire come root sul Mini PC.
#
# Uso:  ./deploy.sh [percorso-cartella-config-del-repo]
#
# Non sovrascrive i file specifici del singolo impianto (secrets.yaml) ne'
# quelli gestiti dall'interfaccia (automations.yaml, scripts.yaml, scenes.yaml).
# -----------------------------------------------------------------------------
set -euo pipefail

# Cartella di config di HA Supervised.
HA_CONFIG_DIR="${HA_CONFIG_DIR:-/usr/share/hassio/homeassistant}"

# Sorgente = la cartella config/ versionata di questo repo.
SRC_DIR="${1:-$(cd "$(dirname "$0")/../config" && pwd)}"

if [[ ! -d "$SRC_DIR" ]]; then
  echo "Cartella config sorgente non trovata: $SRC_DIR" >&2
  exit 1
fi

echo "Sincronizzo la config base: $SRC_DIR -> $HA_CONFIG_DIR"

# Sincronizza i file versionati. Niente --delete: non rimuoviamo file presenti
# solo sul dispositivo (file runtime di HA, personalizzazioni del cliente).
# Gli --exclude proteggono i file per-impianto/gestiti da UI e quelli runtime.
rsync -a \
  --exclude 'secrets.yaml' \
  --exclude 'automations.yaml' \
  --exclude 'scripts.yaml' \
  --exclude 'scenes.yaml' \
  --exclude '.storage/' \
  --exclude '.cloud/' \
  --exclude 'deps/' \
  --exclude 'tts/' \
  --exclude '*.db*' \
  --exclude '*.log*' \
  --exclude '.HA_VERSION' \
  --exclude '.uuid' \
  "$SRC_DIR"/ "$HA_CONFIG_DIR"/

# Solo al primo impianto: crea i file per-sito/gestiti da UI se mancano.
[[ -f "$HA_CONFIG_DIR/secrets.yaml" ]]     || cp "$SRC_DIR/secrets.yaml.example" "$HA_CONFIG_DIR/secrets.yaml"
[[ -f "$HA_CONFIG_DIR/automations.yaml" ]] || echo "[]" > "$HA_CONFIG_DIR/automations.yaml"
[[ -f "$HA_CONFIG_DIR/scripts.yaml" ]]     || echo "{}" > "$HA_CONFIG_DIR/scripts.yaml"
[[ -f "$HA_CONFIG_DIR/scenes.yaml" ]]      || echo "[]" > "$HA_CONFIG_DIR/scenes.yaml"

# Valida la configurazione e poi riavvia Home Assistant Core.
echo "Verifico la configurazione..."
ha core check
echo "Riavvio Home Assistant Core..."
ha core restart

echo "Fatto."
