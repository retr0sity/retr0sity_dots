#!/bin/bash
# ─────────────────────────────────────────────────────────────────
# retr0sity_dots — install script for Fedora
# ─────────────────────────────────────────────────────────────────

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_step()  { echo -e "${BLUE}==>${NC} $1"; }
print_ok()    { echo -e "${GREEN} ✓${NC} $1"; }
print_warn()  { echo -e "${YELLOW} !${NC} $1"; }
print_error() { echo -e "${RED} ✗${NC} $1"; }

echo -e "${CYAN}  retr0sity_dots — Fedora installer${NC}"
echo ""

if ! command -v dnf &>/dev/null; then
    print_error "This script requires Fedora (dnf not found)."
    exit 1
fi
print_ok "Fedora detected"

# ── Add Hyprland COPR ─────────────────────────────────────────────
print_step "Adding Hyprland COPR repository..."
sudo dnf copr enable -y lionheartp/Hyprland
sudo dnf copr enable -y erikreider/swayosd
print_ok "COPRs added"

# ── Install packages ──────────────────────────────────────────────
print_step "Installing packages..."
sudo dnf install -y \
    hyprland \
    hyprlock \
    swaybg \
    xdg-desktop-portal-hyprland \
    qt5-qtwayland \
    qt6-qtwayland \
    waybar \
    dunst \
    libnotify \
    kitty \
    wofi \
    pipewire \
    pipewire-pulseaudio \
    wireplumber \
    pavucontrol \
    wl-clipboard \
    cliphist \
    grim \
    slurp \
    mate-polkit \
    playerctl \
    jetbrains-mono-fonts \
    google-noto-fonts-common \
    papirus-icon-theme \
    blueman \
    network-manager-applet \
    qt6ct \
    kvantum \
    tlp \
    Thunar \
    firefox \
    NetworkManager-tui \
    brightnessctl \
    swayosd

print_ok "Packages installed"

# ── Build wlogout from source ─────────────────────────────────────
print_step "Building wlogout from source..."
if ! command -v wlogout &>/dev/null; then
    sudo dnf install -y meson gcc scdoc gtk3-devel gtk-layer-shell-devel git
    # A new folder each time, so that a second try is not stopped by what the first one left
    BUILD_DIR="$(mktemp -d)"
    git clone --depth 1 https://github.com/ArtsyMacaw/wlogout.git "$BUILD_DIR"
    meson setup "$BUILD_DIR/build" "$BUILD_DIR"
    meson compile -C "$BUILD_DIR/build"
    sudo meson install -C "$BUILD_DIR/build" --no-rebuild
    print_ok "wlogout built and installed"
else
    print_ok "wlogout already installed"
fi

# ── grimblast workaround ──────────────────────────────────────────
print_step "Installing grimblast..."
if ! command -v grimblast &>/dev/null; then
    sudo dnf install -y hyprland-contrib 2>/dev/null || \
    (CONTRIB_DIR="$(mktemp -d)" && \
     git clone --depth 1 https://github.com/hyprwm/contrib.git "$CONTRIB_DIR" && \
     sudo install -m755 "$CONTRIB_DIR/grimblast/grimblast" /usr/local/bin/)
    print_ok "grimblast installed"
fi

# ── Enable services ───────────────────────────────────────────────
print_step "Enabling services..."
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || true
sudo systemctl enable --now bluetooth 2>/dev/null || true
sudo systemctl enable --now tlp 2>/dev/null || true
print_ok "Services enabled"

# ── Copy configs ──────────────────────────────────────────────────
print_step "Installing config files..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/hyprland-backup-$(date +%Y%m%d-%H%M%S)"

for d in hypr waybar dunst kitty wofi wlogout; do
    if [ -d "$HOME/.config/$d" ]; then
        mkdir -p "$BACKUP_DIR"
        cp -r "$HOME/.config/$d" "$BACKUP_DIR/"
    fi
    if [ -d "$SCRIPT_DIR/$d" ]; then
        mkdir -p "$HOME/.config/$d"
        cp -r "$SCRIPT_DIR/$d/"* "$HOME/.config/$d/"
        print_ok "Installed ~/.config/$d"
    fi
done

# The network button in the bar starts this script
sudo install -Dm755 "$SCRIPT_DIR/scripts/nmtui-dark" /usr/local/bin/nmtui-dark
print_ok "Installed nmtui-dark"

# Fedora no longer has polkit-gnome
sed -i "s|/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1|/usr/libexec/polkit-mate-authentication-agent-1|" "$HOME/.config/hypr/hyprland.conf"

sed -i "s|/home/hotzas|/home/$USER|g" \
    "$HOME/.config/hypr/hyprland.conf" \
    "$HOME/.config/hypr/hyprpaper.conf" 2>/dev/null || true

# ── GTK dark mode ─────────────────────────────────────────────────
print_step "Setting GTK dark mode..."
gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
gsettings set org.gnome.desktop.interface gtk-theme Adwaita-dark 2>/dev/null || true

mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
for v in 3.0 4.0; do
cat > "$HOME/.config/gtk-$v/settings.ini" << 'GTKEOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-application-prefer-dark-theme=1
gtk-font-name=Noto Sans 10
gtk-cursor-theme-size=24
GTKEOF
done
print_ok "GTK dark mode configured"

# ── Wallpaper ─────────────────────────────────────────────────────
mkdir -p "$HOME/Pictures"
[ ! -f "$HOME/Pictures/wall.png" ] && \
    print_warn "Place a wallpaper at ~/Pictures/wall.png"

echo ""
echo -e "${GREEN}  Installation complete! Log into Hyprland from your display manager.${NC}"
echo ""

