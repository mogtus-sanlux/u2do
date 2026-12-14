#!/bin/bash
# install-u2do.sh: copy the u2do app's files into your ship's mounted %u2do
# folder on a NativePlanet / GroundSeg device.
#
# Run it ON THE NATIVEPLANET DEVICE (over ssh), from the unpacked folder:
#     sudo bash install-u2do.sh sampel-palnet
#
# Before running it, in your ship's Terminal (dojo) run:
#     |new-desk %u2do
#     |mount %u2do
# After running it, in your ship's Terminal run:
#     |commit %u2do
#     |install our %u2do        (only needed the first time)
#
# It only touches the <pier>/u2do folder. It never touches anything else.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/desk"
SHIP="${1:-}"
SHIP="${SHIP#\~}"
SHIP="$(echo "$SHIP" | tr 'A-Z' 'a-z')"

say()  { printf '%s\n' "$*"; }
die()  { printf '\nPROBLEM: %s\n\n' "$*" >&2; exit 1; }

[ -f "$SRC/desk.bill" ] && [ -f "$SRC/app/u2do.hoon" ] || die "I can't find the app files next to this script (expected a 'desk' folder in $HERE). Make sure you unpacked the whole u2do folder and are running the script from inside it."

if [ "$(id -u)" -ne 0 ] && [ -z "${U2DO_SKIP_ROOT_CHECK:-}" ]; then
  die "This needs administrator rights to reach your ship's files. Run it again with sudo in front:
    sudo bash $0 ${SHIP:-your-ship-name}"
fi

# Where GroundSeg keeps ship folders ("piers"). Override for testing with
# U2DO_VOLUME_ROOTS="dir1 dir2".
ROOTS="${U2DO_VOLUME_ROOTS:-/media/data/docker/volumes /var/lib/docker/volumes}"
GS_SETTINGS="${U2DO_GS_SETTINGS:-/opt/nativeplanet/groundseg/settings/pier}"

find_pier() {
  local s="$1" base
  # a ship moved to a custom drive in GroundSeg
  if [ -f "$GS_SETTINGS/$s.json" ]; then
    base="$(sed -n 's/.*"custom_pier_location"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$GS_SETTINGS/$s.json" | head -1)"
    if [ -n "$base" ] && [ -d "$base/$s" ]; then echo "$base/$s"; return; fi
  fi
  for r in $ROOTS; do
    if [ -d "$r/$s/_data/$s" ]; then echo "$r/$s/_data/$s"; return; fi
  done
  if command -v docker >/dev/null 2>&1; then
    base="$(docker volume inspect -f '{{.Mountpoint}}' "$s" 2>/dev/null || true)"
    if [ -n "$base" ] && [ -d "$base/$s" ]; then echo "$base/$s"; return; fi
  fi
}

if [ -z "$SHIP" ]; then
  # no name given: look for any ship that has a mounted u2do folder
  found=()
  for r in $ROOTS; do
    for d in "$r"/*/_data/*/u2do; do [ -d "$d" ] && found+=("$d"); done
  done
  if [ "${#found[@]}" -eq 1 ]; then
    DESK="${found[0]}"
  elif [ "${#found[@]}" -gt 1 ]; then
    say "I found more than one ship with a u2do folder:"; printf '   %s\n' "${found[@]}"
    die "Run the script again with your ship's name, like:  sudo bash $0 sampel-palnet"
  else
    die "I couldn't find a mounted u2do folder. Run the script with your ship's name (sudo bash $0 sampel-palnet), and make sure you ran  |new-desk %u2do  and  |mount %u2do  in your ship's Terminal first."
  fi
else
  PIER="$(find_pier "$SHIP")"
  [ -n "$PIER" ] || die "I couldn't find the ship folder for ~$SHIP. Check the spelling (no ~ needed), and that the ship is set up in GroundSeg on this device."
  DESK="$PIER/u2do"
  [ -d "$DESK" ] || die "Found your ship at $PIER, but there's no 'u2do' folder in it yet. In your ship's Terminal, run  |new-desk %u2do  and then  |mount %u2do , wait a few seconds, then run this script again."
fi

# Safety check: a mounted desk always has a sys.kelvin file
[ -f "$DESK/sys.kelvin" ] || die "$DESK doesn't look like a mounted desk (no sys.kelvin inside). Run  |mount %u2do  in your ship's Terminal and try again."

say "Ship's u2do folder: $DESK"
OWNER="$(stat -c '%u:%g' "$DESK")"

# Replace the folder's contents with the app's files
find "$DESK" -mindepth 1 -delete
cp -R "$SRC"/. "$DESK"/
chown -R "$OWNER" "$DESK"
chmod -R u+rwX,go+rX "$DESK"

count="$(find "$DESK" -type f | wc -l | tr -d ' ')"
say ""
say "Done! Copied $count files into $DESK"
say ""
say "Now go back to your ship's Terminal and type:"
say "    |commit %u2do"
say "and, if this is the first time you're installing u2do:"
say "    |install our %u2do"
