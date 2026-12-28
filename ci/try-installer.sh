#!/bin/bash
# Runs one install script as a new user, and looks whether everything arrived. Only for a throwaway container:
# it lets that user do everything without a password. Used by .github/workflows/installers.yml.
set -e
[ -f /.dockerenv ] || { echo "Only run this in a container."; exit 1; }
script="$1"
useradd -m tester
echo 'tester ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/tester
cp -r /dots /home/tester/dots && chown -R tester /home/tester/dots

sudo -u tester -H env USER=tester bash "/home/tester/dots/$script" < /dev/null

missing=()
programs=(Hyprland hyprlock waybar dunst kitty wofi swaybg grim slurp wl-copy cliphist playerctl brightnessctl swayosd-server nmtui nmtui-dark)
# install.sh leaves out the AUR packages if there is no AUR helper, and says so
[ "$script" = install.sh ] || programs+=(grimblast wlogout)
for program in "${programs[@]}"; do command -v "$program" > /dev/null || missing+=("$program"); done
for folder in hypr waybar dunst kitty wofi wlogout; do [ -d "/home/tester/.config/$folder" ] || missing+=("~/.config/$folder"); done
agent=$(sed -n 's/^exec-once = \(.*polkit.*\)$/\1/p' /home/tester/.config/hypr/hyprland.conf)
[ -x "$agent" ] || missing+=("$agent")
grep -q /home/hotzas /home/tester/.config/hypr/hyprland.conf && missing+=("the right user name in hyprland.conf")
if [ ${#missing[@]} -gt 0 ]; then printf 'MISSING: %s\n' "${missing[@]}"; exit 1; fi
echo "Everything is there."
