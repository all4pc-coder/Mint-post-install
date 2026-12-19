#!/usr/bin/env bash
# ==============================================================================
# Linux Mint 22.3 (Cinnamon) Post-Installation Setup & Optimization Script
# ==============================================================================
set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[+] $1${NC}"; }
info() { echo -e "${BLUE}[i] $1${NC}"; }
warn() { echo -e "${YELLOW}[!] $1${NC}"; }

if [[ $EUID -ne 0 ]]; then
   echo "Error: This script must be run as root (or with sudo)." 1>&2
   exit 1
fi

TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME=$(eval echo "~$TARGET_USER")

# Ensure script runs relative to its own repository directory
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

log "Starting Linux Mint 22.3 Post-Installation Setup..."
info "Target User: $TARGET_USER (Home: $TARGET_HOME)"

log "Step 1: Updating Package Repositories..."
apt update && apt upgrade -y

log "Step 2: Installing Codecs, Utilities & Notification Daemon..."
apt install -y mint-meta-codecs ghostscript imagemagick poppler-utils ffmpeg xclip libnotify-bin inxi micro htop curl git shellcheck preload devilspie2 batcat rlwrap nemo-terminal

log "Step 3: Enabling UFW Firewall..."
systemctl is-active --quiet ufw || ufw --force enable

log "Step 4: System Performance Tuning..."
SYSCTL_CONF="/etc/sysctl.d/99-mint-tweaks.conf"
if [[ ! -f "$SYSCTL_CONF" ]]; then
    echo "vm.swappiness=10" > "$SYSCTL_CONF"
    sysctl -p "$SYSCTL_CONF" || sysctl vm.swappiness=10
fi
systemctl enable --now fstrim.timer

log "Step 5: Configuring User Environment in .bashrc..."
USER_BASHRC="$TARGET_HOME/.bashrc"
MARKER="# >>> Linux Mint Post-Install Customizations >>>"

if [[ -f "$USER_BASHRC" ]] && ! grep -q "$MARKER" "$USER_BASHRC"; then
    cat << 'EOF' >> "$USER_BASHRC"

# >>> Linux Mint Post-Install Customizations >>>
HISTCONTROL='ignoredups'
HISTSIZE=5000
HISTFILESIZE=5000

# System & File Aliases
alias update="sudo apt update && sudo apt upgrade -y"
alias cleanup="sudo apt autoremove -y && sudo apt clean"
alias sysinfo="inxi -Fz"
alias png2webp="convert"
alias bat="batcat"
alias ll="ls -alhF"
alias la="ls -aF"
alias l="ls -CF"
alias lsl="ll | less"
alias ..='echo "cd .."; cd ..'

pdfcompress() {
    gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/ebook \
       -dNOPAUSE -dQUIET -dBATCH -sOutputFile="${1%.pdf}_compressed.pdf" "$1"
}

# Cheat.sh CLI & Completion
[[ -f ~/.bash.d/cht.sh ]] && . ~/.bash.d/cht.sh
alias cht="cht.sh"
alias cht-offline='mkdir -p ~/.cht.sh && sed -i "/^CHTSH_URL=/d" ~/.cht.sh/cht.sh.conf 2>/dev/null; echo "CHTSH_URL=http://localhost:8002" >> ~/.cht.sh/cht.sh.conf && echo "cht.sh switched to OFFLINE mode (localhost:8002)"'
alias cht-online='mkdir -p ~/.cht.sh && sed -i "/^CHTSH_URL=/d" ~/.cht.sh/cht.sh.conf 2>/dev/null; echo "CHTSH_URL=https://cht.sh" >> ~/.cht.sh/cht.sh.conf && echo "cht.sh switched to ONLINE mode (https://cht.sh)"'
alias cht-docker-start='sudo docker compose -f ~/cheat.sh-local/docker-compose.yml start && echo "cheat.sh Docker container STARTED"'
alias cht-docker-stop='sudo docker compose -f ~/cheat.sh-local/docker-compose.yml stop && echo "cheat.sh Docker container STOPPED"'

# BICS (Bash Interactive Completion / Utilities)
[[ -f ~/.bics/bics ]] && . ~/.bics/bics

# Custom Prompt & Directory Colors
export PS1="\[\e[0;38;5;120m\]\u\[\e[0m\]@\[\e[0;38;5;141m\]\h\[\e[0m\]:\[\e[1;38;5;117m\]\w\[\e[0m\]\$ "
export LS_COLORS="$LS_COLORS:di=01;38;5;117:ow=01;38;5;117:"
# <<< Linux Mint Post-Install Customizations <<<
EOF
fi

log "Step 6: Deploying User Scripts & Nemo Actions..."
USER_BIN="$TARGET_HOME/.local/bin"
NEMO_DIR="$TARGET_HOME/.local/share/nemo/actions"
mkdir -p "$USER_BIN" "$NEMO_DIR"

# Deploy helper scripts
for helper_script in organize_photos.sh patch_nemo_terminal.sh; do
    if [[ -f "$helper_script" ]]; then
        info "Installing helper script: $helper_script"
        cp "$helper_script" "$USER_BIN/"
        chmod 755 "$USER_BIN/$helper_script"
    fi
done

# Deploy Nemo actions and inject target username into Exec paths
for action_file in *.nemo_action; do
    if [[ -f "$action_file" ]]; then
        info "Installing context action: $action_file"
        sed "s/YOUR_USERNAME/$TARGET_USER/g" "$action_file" > "$NEMO_DIR/$action_file"
        chmod 644 "$NEMO_DIR/$action_file"
    fi
done

chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.local/bin" "$TARGET_HOME/.local/share/nemo"

log "Step 7: Installing bics, cheat.sh, Devilspie2 & Nemo Terminal Theme..."

# 1. Install or update bics
BICS_DIR="$TARGET_HOME/.bics"
if [[ ! -d "$BICS_DIR" ]]; then
    info "Cloning bics..."
    sudo -u "$TARGET_USER" git clone https://github.com/bahamas10/bics "$BICS_DIR"
else
    info "Updating existing bics repository..."
    sudo -u "$TARGET_USER" git -C "$BICS_DIR" pull --quiet || true
fi

# 2. Install cheat.sh CLI, tab completion, and default config
info "Installing cht.sh CLI and tab completion..."
curl -fsSL https://cht.sh -o /usr/local/bin/cht.sh
chmod 755 /usr/local/bin/cht.sh

BASH_D="$TARGET_HOME/.bash.d"
mkdir -p "$BASH_D"
curl -fsSL https://cheat.sh -o "$BASH_D/cht.sh"
if grep -q "_cht_complete" "$BASH_D/cht.sh" && ! grep -q "complete -F _cht_complete cht.sh cht" "$BASH_D/cht.sh"; then
    echo "complete -F _cht_complete cht.sh cht" >> "$BASH_D/cht.sh"
fi

CHTSH_CONF_DIR="$TARGET_HOME/.cht.sh"
mkdir -p "$CHTSH_CONF_DIR"
if [[ ! -f "$CHTSH_CONF_DIR/cht.sh.conf" ]]; then
    printf 'CHTSH_QUERY_OPTIONS="style=native"\nCHTSH_URL=https://cht.sh' > "$CHTSH_CONF_DIR/cht.sh.conf"
fi
chown -R "$TARGET_USER:$TARGET_USER" "$BASH_D" "$CHTSH_CONF_DIR"

# 3. Configure Devilspie2 rules and autostart
DS2_DIR="$TARGET_HOME/.config/devilspie2"
AUTOSTART_DIR="$TARGET_HOME/.config/autostart"
mkdir -p "$DS2_DIR" "$AUTOSTART_DIR"
if [[ -f "windows.lua" ]]; then
    cp "windows.lua" "$DS2_DIR/windows.lua"
fi

cat << 'EOF' > "$AUTOSTART_DIR/devilspie2.desktop"
[Desktop Entry]
Type=Application
Name=Devilspie2
Comment=Window matching utility
Exec=devilspie2
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
EOF
chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.config/devilspie2" "$AUTOSTART_DIR"

# 4. Patch nemo-terminal colors
if [[ -x "$USER_BIN/patch_nemo_terminal.sh" ]]; then
    "$USER_BIN/patch_nemo_terminal.sh"
fi

log "Step 8: System Cleanup..."
apt autoremove -y
apt clean

log "Post-installation tweaks complete!"
