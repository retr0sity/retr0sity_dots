#!/bin/bash
# ─────────────────────────────────────────────────────────────────
# retr0sity_dots — install script for openSUSE Tumbleweed
# NOTE: Requires Tumbleweed (rolling). Leap is not supported.
# ─────────────────────────────────────────────────────────────────

set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

print_step()  { echo -e "${BLUE}==>${NC} $1"; }
print_ok()    { echo -e "${GREEN} ✓${NC} $1"; }
print_warn()  { echo -e "${YELLOW} !${NC} $1"; }

echo -e "${CYAN}  retr0sity_dots — openSUSE Tumbleweed installer${NC}"
echo ""

if ! command -v zypper &>/dev/null; then
    echo -e "${RED}This script requires openSUSE (zypper not found).${NC}"; exit 1
fi

# Verify Tumbleweed
if ! grep -q "Tumbleweed" /etc/os-release 2>/dev/null; then
    print_warn "openSUSE Leap is not supported — Hyprland requires Tumbleweed."
    exit 1
fi
print_ok "openSUSE Tumbleweed detected"

# ── Add Hyprland repo ─────────────────────────────────────────────
print_step "Adding Hyprland repository..."
sudo zypper addrepo -f https://download.opensuse.org/repositories/X11:Wayland/openSUSE_Tumbleweed/ wayland
sudo zypper --gpg-auto-import-keys refresh
print_ok "Repository added"

# ── Install packages ──────────────────────────────────────────────
print_step "Installing packages..."
sudo zypper install -y \
    hyprland \
    hyprlock \
    swaybg \
    xdg-desktop-portal-hyprland \
    libqt5-qtwayland \
    qt6-wayland \
    waybar \
    dunst \
    libnotify4 \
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
    polkit-gnome \
    playerctl \
    jetbrains-mono-fonts \
    google-noto-sans-fonts \
    papirus-icon-theme \
    blueman \
    NetworkManager-applet \
    qt6ct \
    kvantum-qt6 \
    tlp \
    thunar \
    MozillaFirefox \
    NetworkManager-tui \
    brightnessctl \
    wlogout

print_ok "Packages installed"

# ── swayosd from source ──────────────────────────────────────────────
print_step "Building swayosd..."
if ! command -v swayosd-server &>/dev/null; then
    sudo zypper install -y git cargo gcc meson sassc glib2-devel gtk4-devel gtk4-layer-shell-devel \
        libpulse-devel libinput-devel libevdev-devel systemd-devel dbus-1-devel
    # A new folder each time, so that a second try is not stopped by what the first one left
    BUILD_DIR="$(mktemp -d)"
    git clone --depth 1 https://github.com/ErikReider/SwayOSD.git "$BUILD_DIR"
    meson setup "$BUILD_DIR/build" "$BUILD_DIR" --buildtype release --prefix /usr
    meson compile -C "$BUILD_DIR/build"
    sudo meson install -C "$BUILD_DIR/build" --no-rebuild
    print_ok "swayosd installed"
fi

# ── grimblast ─────────────────────────────────────────────────────
print_step "Installing grimblast..."
if ! command -v grimblast &>/dev/null; then
    sudo zypper install -y git
    CONTRIB_DIR="$(mktemp -d)"
    git clone --depth 1 https://github.com/hyprwm/contrib.git "$CONTRIB_DIR"
    sudo install -m755 "$CONTRIB_DIR/grimblast/grimblast" /usr/local/bin/
    print_ok "grimblast installed"
fi

# ── Services ──────────────────────────────────────────────────────
systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || true
sudo systemctl enable --now bluetooth 2>/dev/null || true
sudo systemctl enable --now tlp 2>/dev/null || true
print_ok "Services enabled"

# ── Configs ───────────────────────────────────────────────────────
print_step "Installing config files..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/hyprland-backup-$(date +%Y%m%d-%H%M%S)"

for d in hypr waybar dunst kitty wofi wlogout; do
    [ -d "$HOME/.config/$d" ] && mkdir -p "$BACKUP_DIR" && \
        cp -r "$HOME/.config/$d" "$BACKUP_DIR/"
    [ -d "$SCRIPT_DIR/$d" ] && mkdir -p "$HOME/.config/$d" && \
        cp -r "$SCRIPT_DIR/$d/"* "$HOME/.config/$d/" && \
        print_ok "Installed ~/.config/$d"
done

# The network button in the bar starts this script
sudo install -Dm755 "$SCRIPT_DIR/scripts/nmtui-dark" /usr/local/bin/nmtui-dark
print_ok "Installed nmtui-dark"

# openSUSE keeps the password window in another folder
AGENT="$(rpm -ql polkit-gnome | grep 'authentication-agent-1$' | head -1)"
sed -i "s|/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1|$AGENT|" "$HOME/.config/hypr/hyprland.conf"

sed -i "s|/home/hotzas|/home/$USER|g" \
    "$HOME/.config/hypr/hyprland.conf" \
    "$HOME/.config/hypr/hyprpaper.conf" 2>/dev/null || true

gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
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

mkdir -p "$HOME/Pictures"
[ ! -f "$HOME/Pictures/wall.png" ] && \
    print_warn "Place a wallpaper at ~/Pictures/wall.png"

echo ""
echo -e "${GREEN}  Done! Log into Hyprland from your display manager.${NC}"
echo ""

