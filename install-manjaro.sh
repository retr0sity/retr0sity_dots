#!/bin/bash
# ─────────────────────────────────────────────────────────────────
# retr0sity_dots — install script for Manjaro
# NOTE: Manjaro may ship older Hyprland versions. If you experience
# issues, consider switching to the AUR version via pamac.
# ─────────────────────────────────────────────────────────────────

set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

print_step()  { echo -e "${BLUE}==>${NC} $1"; }
print_ok()    { echo -e "${GREEN} ✓${NC} $1"; }
print_warn()  { echo -e "${YELLOW} !${NC} $1"; }

echo -e "${CYAN}  retr0sity_dots — Manjaro installer${NC}"
echo ""

if ! command -v pamac &>/dev/null && ! command -v pacman &>/dev/null; then
    echo -e "${RED}This script requires Manjaro.${NC}"; exit 1
fi

print_warn "Manjaro may ship an older version of Hyprland."
print_warn "If you encounter config errors, check: https://wiki.hyprland.org/Configuring/"
echo ""

# ── Packages ────────────────────────────────────────────
print_step "Installing packages..."
sudo pacman -Syu --needed --noconfirm \
    hyprland hyprlock swaybg xdg-desktop-portal-hyprland \
    qt5-wayland qt6-wayland waybar dunst libnotify kitty wofi \
    pipewire pipewire-pulse wireplumber pavucontrol \
    wl-clipboard cliphist grim slurp polkit-gnome playerctl \
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji \
    papirus-icon-theme blueman network-manager-applet \
    qt6ct kvantum tlp thunar firefox networkmanager brightnessctl swayosd \
    git base-devel
print_ok "Packages installed"

# ── Packages from the AUR ─────────────────────────────────────────
# pacman does not have these, so they are built here
import_keys() {
    # A signed package names the key of its author. Without that key the signature cannot be checked.
    local key
    for key in $(sed -n 's/^[[:space:]]*validpgpkeys = //p' .SRCINFO); do
        gpg --list-keys "$key" &>/dev/null || \
            gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "$key" || return 1
    done
}
for p in wlogout grimblast-git bibata-cursor-theme-bin; do
    pacman -Q "$p" &>/dev/null && continue
    print_step "Building $p..."
    BUILD_DIR="$(mktemp -d)"
    if git clone --depth 1 "https://aur.archlinux.org/$p.git" "$BUILD_DIR" && \
        (cd "$BUILD_DIR" && import_keys && makepkg -si --needed --noconfirm); then
        print_ok "$p installed"
    else
        print_warn "$p could not be installed. Try later: pamac build $p"
    fi
done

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

sed -i "s|/home/hotzas|/home/$USER|g" \
    "$HOME/.config/hypr/hyprland.conf" \
    "$HOME/.config/hypr/hyprpaper.conf" 2>/dev/null || true

# ── GTK dark mode ─────────────────────────────────────────────────
gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
for v in 3.0 4.0; do
cat > "$HOME/.config/gtk-$v/settings.ini" << 'GTKEOF'
[Settings]
gtk-theme-name=Breeze-Dark
gtk-application-prefer-dark-theme=1
gtk-font-name=Noto Sans 10
gtk-cursor-theme-size=24
GTKEOF
done
print_ok "GTK dark mode configured"

mkdir -p "$HOME/Pictures"
[ ! -f "$HOME/Pictures/wall.png" ] && \
    print_warn "Place a wallpaper at ~/Pictures/wall.png"

echo ""
echo -e "${GREEN}  Done! Log into Hyprland from your display manager.${NC}"
echo ""

