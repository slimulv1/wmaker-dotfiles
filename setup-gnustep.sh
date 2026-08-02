#!/usr/bin/env bash
# GNUstep/WindowMaker Setup Script
set -euo pipefail
IFS=$'\n\t'

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[✗]${NC} $1"; }
info() { echo -e "${CYAN}[i]${NC} $1"; }

check_installed() {
  pacman -Qi "$1" &>/dev/null
}

# ─── Repos ───
REPO_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
if ! pacman -Qi yay &>/dev/null; then
  if pacman -Qi paru &>/dev/null; then
    AUR_HELPER=paru
    log "AUR helper: paru"
  else
    info "No AUR helper found. Install yay? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      sudo pacman -S --needed git base-devel
      cd /tmp && git clone https://aur.archlinux.org/yay.git && cd yay && makepkg -si
      cd ~
      AUR_HELPER=yay
    else
      AUR_HELPER=""
    fi
  fi
else
  AUR_HELPER=yay
  log "AUR helper: yay"
fi

# ─── 0. DEPLOY DOTFILES ───
# When run from this repo, copy the configs straight into the home directory.
# User only needs: clone repo -> cd into it -> run this script. Detected by the
# presence of .config/ and GNUstep/ next to the script (i.e. the repo checkout,
# not a copy in ~/GNUstep/scripts).
deploy_status="not run"
if [[ -d "$REPO_DIR/.config" && -d "$REPO_DIR/GNUstep" && "$REPO_DIR" != "$HOME/GNUstep/scripts" ]]; then
  info "Dotfiles repository detected at $REPO_DIR"
  info "Deploy configs (.config, GNUstep, .Xresources, scripts) to $HOME? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    for pkg in rofi dunst fastfetch picom kitty fish; do
      if [[ -d "$REPO_DIR/.config/$pkg" ]]; then
        mkdir -p "$HOME/.config"
        cp -r "$REPO_DIR/.config/$pkg" "$HOME/.config/"
        log "Deployed .config/$pkg"
      fi
    done
    if [[ -f "$REPO_DIR/.Xresources" ]]; then
      cp "$REPO_DIR/.Xresources" "$HOME/.Xresources"
      log "Deployed .Xresources"
    fi
    if [[ -d "$REPO_DIR/GNUstep" ]]; then
      mkdir -p "$HOME/GNUstep"
      cp -r "$REPO_DIR/GNUstep/." "$HOME/GNUstep/"
      log "Deployed GNUstep/"
    fi
    if [[ -d "$REPO_DIR/scripts" ]]; then
      mkdir -p "$HOME/GNUstep/scripts"
      cp -r "$REPO_DIR/scripts/." "$HOME/GNUstep/scripts/"
      log "Deployed scripts to ~/GNUstep/scripts"
    fi
    # Configs were authored with /home/magnus absolute paths; rewrite them for
    # the current user so the WM config actually works.
    if [[ "$HOME" != "/home/magnus" ]]; then
      find "$HOME/GNUstep" "$HOME/.Xresources" -type f 2>/dev/null | while IFS= read -r f; do
        grep -q "/home/magnus" "$f" && sed -i 's|/home/magnus|'"$HOME"'|g' "$f"
      done
      log "Rewrote /home/magnus -> $HOME in deployed configs"
    fi
    deploy_status="deployed"
  else
    warn "Skipping deploy — copy configs manually"
    deploy_status="skipped"
  fi
fi

# ─── 1. CORE ───
CORE_PKGS=(
  feh rofi dunst conky picom sxhkd fcitx5 kitty
  scrot xclip playerctl light pacman-contrib fish fastfetch
  network-manager-applet blueman polkit-gnome thunar zenity
  xterm python-pywal16
)

MISSING_CORE=()
for pkg in "${CORE_PKGS[@]}"; do
  check_installed "$pkg" || MISSING_CORE+=("$pkg")
done

if [[ ${#MISSING_CORE[@]} -gt 0 ]]; then
  warn "Missing core packages: ${MISSING_CORE[*]}"
  info "Install core packages? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed "${MISSING_CORE[@]}"
    log "Core packages installed"
  fi
else
  log "All core packages already installed"
fi

# ─── 2. WINDOWMAKER (GIT BUILD) ───
# WindowMaker is built from the latest git commit of
# https://github.com/window-maker/wmaker rather than installed from the
# pacman package — "windowmaker" has therefore been removed from CORE_PKGS
# above. Requires sudo for `make install`.
WM_REPO_URL="https://github.com/window-maker/wmaker.git"
WM_BUILD_DIR="$HOME/.cache/wmaker-build"
WM_LAST_COMMIT_FILE="$HOME/GNUstep/scripts/.wmaker-last-commit"

# Build toolchain (base-devel pieces) + library dependencies.
WM_BUILD_DEPS=(
  git make gcc autoconf automake libtool pkg-config gettext
  fontconfig giflib imagemagick libexif libjpeg-turbo libpng
  libtiff libwebp libx11 libxext libxft libxinerama libxmu
  libxpm libxrandr pango xorg-xset
)

wm_build_status="not checked"

# patch_wmaker_version (version bump 0.96.0 -> 0.97.0 + commit/build-time in
# --version) is shared with do-wmaker-rebuild.sh. In this repo it lives in the
# scripts/ subdir next to this installer.
if [[ -f "$REPO_DIR/scripts/wm-build-lib.sh" ]]; then
  source "$REPO_DIR/scripts/wm-build-lib.sh"
else
  source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/wm-build-lib.sh"
fi

build_wmaker_from_git() {
  local build_dir="$WM_BUILD_DIR"

  # `make install` overwrites /usr/bin/wmaker, so drop the pacman package
  # first if it is installed. -Rn keeps the shared-lib deps the git build
  # needs at runtime (-Rns would remove them once unused by pacman).
  if check_installed windowmaker; then
    warn "The pacman package 'windowmaker' is installed; the git build will overwrite its files"
    info "Remove the pacman windowmaker package first? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      sudo pacman -Rn windowmaker
      log "Removed pacman windowmaker package"
    else
      warn "Continuing anyway — pacman may report the overwritten files as conflicts"
    fi
  fi

  # Clone into a cache dir, or update an existing clone. Failures are caught
  # so a network hiccup doesn't abort the whole setup.
  if [[ ! -d "$build_dir/.git" ]]; then
    rm -rf "$build_dir"
    info "Cloning WindowMaker source into $build_dir ..."
    if ! git clone --quiet "$WM_REPO_URL" "$build_dir"; then
      err "Failed to clone WindowMaker source"
      return 1
    fi
  else
    info "Updating WindowMaker source in $build_dir ..."
    # Reset leftover version patches and generated untracked files so the
    # pull can never conflict (locally-modified configure.ac/main.c or
    # build artifacts like doc/wmaker.1, wmlib/wmlib.pc).
    if ! ( git -C "$build_dir" fetch --quiet origin \
        && git -C "$build_dir" checkout -q master \
        && git -C "$build_dir" checkout -q -- configure.ac src/main.c 2>/dev/null \
        && git -C "$build_dir" clean -fdx --quiet \
        && git -C "$build_dir" pull --ff-only --quiet ); then
      err "Failed to update WindowMaker source"
      return 1
    fi
  fi

  # Build (failures are caught so the rest of the setup can still run).
  if ! ( cd "$build_dir" \
      && patch_wmaker_version \
      && ./autogen.sh \
      && ./configure --prefix=/usr --sysconfdir=/etc \
      && make -j"$(nproc)" ); then
    err "WindowMaker build failed — see output above"
    return 1
  fi
  log "Build succeeded"

  if ! sudo make -C "$build_dir" install; then
    err "WindowMaker install failed"
    return 1
  fi
  sudo ldconfig || true

  # Record the abbreviated hash so check-wmaker-update.sh / do-wmaker-rebuild.sh
  # (%h exact-compare) match; this section's own check below is prefix-based.
  local new_hash
  new_hash=$(git -C "$build_dir" log -1 --format=%h)
  printf '%s\n' "$new_hash" > "$WM_LAST_COMMIT_FILE"
  log "WindowMaker installed from git (commit $new_hash)"
}

# A git-built wmaker = one on PATH that is NOT owned by the pacman package.
# NOTE: pacman -Qo reads the package file DB, not file hashes — if the pacman
# package was kept and then overwritten by `make install`, this still reports
# it as the pacman build and re-prompts on every run. The remove-first logic
# above is intended to prevent that state.
wmaker_is_git_build=false
if command -v wmaker &>/dev/null; then
  if ! pacman -Qo "$(command -v wmaker)" &>/dev/null; then
    wmaker_is_git_build=true
  else
    warn "wmaker on PATH is the pacman 'windowmaker' package, not a git build"
  fi
fi

# Hash of the last successful git build (written by this section or by
# do-wmaker-rebuild.sh — may be abbreviated or full).
last_built_hash=""
if [[ -f "$WM_LAST_COMMIT_FILE" ]]; then
  last_built_hash=$(<"$WM_LAST_COMMIT_FILE") || true
fi

# Latest remote commit on master (full 40-char hash). Queried directly so
# the check works even before the source is cloned.
remote_hash=""
if remote_ref=$(timeout 15 git ls-remote "$WM_REPO_URL" refs/heads/master 2>/dev/null); then
  remote_hash=${remote_ref%%$'\t'*}
fi

# Up to date = git build present AND stored hash is a prefix of the current
# remote hash (handles both abbreviated and full stored hashes).
wmaker_uptodate=false
if $wmaker_is_git_build && [[ -n "$remote_hash" && -n "$last_built_hash" \
  && "$remote_hash" == "$last_built_hash"* ]]; then
  wmaker_uptodate=true
  wm_build_status="up to date ($last_built_hash)"
  log "WindowMaker already up to date (commit $last_built_hash)"
fi

if $wmaker_uptodate; then
  :
elif [[ -z "$remote_hash" ]]; then
  # Could not reach GitHub — trust a local clone that matches the last
  # build rather than prompting for a build that cannot be fetched.
  if [[ -d "$WM_BUILD_DIR/.git" ]]; then
    local_hash=$(git -C "$WM_BUILD_DIR" rev-parse HEAD 2>/dev/null) || true
    if [[ -n "$local_hash" && -n "$last_built_hash" && "$local_hash" == "$last_built_hash"* ]]; then
      wm_build_status="up to date (offline check)"
      log "WindowMaker matches last build (could not reach remote)"
    else
      warn "Skipping WindowMaker build — could not determine latest commit (network down?)"
      wm_build_status="skipped (no network)"
    fi
  else
    warn "Skipping WindowMaker build — could not determine latest commit (network down?)"
    wm_build_status="skipped (no network)"
  fi
else
  if $wmaker_is_git_build; then
    info "WindowMaker update available (built: ${last_built_hash:-none}, latest: ${remote_hash:0:8})"
  else
    info "WindowMaker is not installed from git (missing or pacman package)"
  fi
  info "Build WindowMaker from latest git? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    MISSING_WM_DEPS=()
    for pkg in "${WM_BUILD_DEPS[@]}"; do
      check_installed "$pkg" || MISSING_WM_DEPS+=("$pkg")
    done

    wm_deps_ok=true
    if [[ ${#MISSING_WM_DEPS[@]} -gt 0 ]]; then
      warn "Missing WindowMaker build dependencies: ${MISSING_WM_DEPS[*]}"
      info "Install missing build dependencies? (y/n)"
      read -r yn || true
      if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
        sudo pacman -S --needed "${MISSING_WM_DEPS[@]}"
        log "Build dependencies installed"
      else
        warn "Skipping WindowMaker build (build dependencies missing)"
        wm_build_status="skipped (missing deps)"
        wm_deps_ok=false
      fi
    fi

    if $wm_deps_ok; then
      if build_wmaker_from_git; then
        wm_build_status="built from git"
      else
        wm_build_status="build failed (see errors above)"
      fi
    fi
  else
    info "Skipping WindowMaker git build"
    wm_build_status="skipped by user"
  fi
fi

# ─── 3. DOCKAPPS ───
DOCKAPPS_PKGS=(
  wmclock wmcore wmnet wmnetload wmshutdown wmsystemtray
)
# System tray helpers (official repo): pasystray = speaker volume tray icon
# (native libpulse → XEmbed), snixembed = StatusNotifierItem → XEmbed proxy so
# SNI-only apps (Equibop, Discord) appear in wmsystemtray.
TRAY_PKGS=(
  pasystray
  snixembed
)

DOCKAPPS_AUR=(
  wmbutton wmdots wmifs wmifinfo wmmemload
  wmmixer wmcpuload wmmemfree wmclockmon wmtime wmmon wmagnify
  libdockapp
)

MISSING_DOCKAPPS=()
for pkg in "${DOCKAPPS_PKGS[@]}"; do
  check_installed "$pkg" || MISSING_DOCKAPPS+=("$pkg")
done

if [[ ${#MISSING_DOCKAPPS[@]} -gt 0 ]]; then
  warn "Missing dockapps: ${MISSING_DOCKAPPS[*]}"
  info "Install dockapps from pacman? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed "${MISSING_DOCKAPPS[@]}"
    log "Dockapps installed"
  fi
fi

if [[ -n "${AUR_HELPER:-}" ]]; then
  MISSING_DOCKAPPS_AUR=()
  for pkg in "${DOCKAPPS_AUR[@]}"; do
    check_installed "$pkg" || MISSING_DOCKAPPS_AUR+=("$pkg")
  done

  if [[ ${#MISSING_DOCKAPPS_AUR[@]} -gt 0 ]]; then
    warn "Missing AUR dockapps: ${MISSING_DOCKAPPS_AUR[*]}"
    info "Install AUR dockapps? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      $AUR_HELPER -S --needed "${MISSING_DOCKAPPS_AUR[@]}"
      log "AUR dockapps installed"
    fi
  fi
fi

# System tray helpers (official repo): needed for the wmsystemtray dockapp to
# show a speaker-volume icon (pasystray) and to proxy SNI-only apps like
# Equibop/Discord into the tray (snixembed).
MISSING_TRAY=()
for pkg in "${TRAY_PKGS[@]}"; do
  check_installed "$pkg" || MISSING_TRAY+=("$pkg")
done

if [[ ${#MISSING_TRAY[@]} -gt 0 ]]; then
  warn "Missing tray helpers: ${MISSING_TRAY[*]}"
  info "Install tray helpers from pacman? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed "${MISSING_TRAY[@]}"
    log "Tray helpers installed"
  fi
fi

# ─── 3b. WMCIRNO (SOURCE BUILD) ───
# wmcirno (https://github.com/slimulv1/wmcirno) is an animated Cirno dockapp
# built from source — it is not in the repos/AUR. Requires libdockapp (in
# DOCKAPPS_AUR above) plus the X dev libs (already present from the wmaker
# build). Installs a single binary to ~/.local/bin (in PATH via profile.d).
WMCIRNO_REPO_URL="https://github.com/slimulv1/wmcirno.git"
WMCIRNO_BUILD_DIR="$HOME/.cache/wmcirno-build"
WMCIRNO_BIN="$HOME/.local/bin/wmcirno"

if [[ -x "$WMCIRNO_BIN" ]]; then
  log "wmcirno already installed"
else
  info "wmcirno (animated Cirno dockapp) not found at $WMCIRNO_BIN"
  info "Build and install wmcirno from git? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    if [[ ! -d "$WMCIRNO_BUILD_DIR/.git" ]]; then
      info "Cloning wmcirno source into $WMCIRNO_BUILD_DIR ..."
      if ! git clone --quiet "$WMCIRNO_REPO_URL" "$WMCIRNO_BUILD_DIR"; then
        err "Failed to clone wmcirno source"
      fi
    else
      git -C "$WMCIRNO_BUILD_DIR" pull --ff-only --quiet || true
    fi
    if [[ -d "$WMCIRNO_BUILD_DIR/.git" ]] \
       && ( cd "$WMCIRNO_BUILD_DIR" && make ); then
      install -Dm755 "$WMCIRNO_BUILD_DIR/wmcirno" "$WMCIRNO_BIN"
      log "wmcirno installed to $WMCIRNO_BIN"
    else
      err "wmcirno build failed"
    fi
  fi
fi

# ─── 3c. SNIXEMBED (PATCHED SOURCE BUILD) ───
# The pacman snixembed (0.3.3) has two rendering bugs that make SNI-only apps
# like Equibop/Discord display as oversized full-bleed blobs in wmsystemtray:
#   1. ARGB→RGBA conversion walks 3 bytes/step instead of 4, corrupting alpha.
#   2. scale_pixbuf() stretches the icon to fill the whole 24px slot with no
#      padding, so it dwarfs the ~14-16px glyphs drawn by GTK tray clients.
# We build the fixed version from git and install to ~/.local/bin (earlier in
# PATH than /usr/bin), so the patched binary always wins.
SNIXEMBED_REPO_URL="https://github.com/bbqsrc/snixembed.git"
SNIXEMBED_BUILD_DIR="$HOME/.cache/snixembed-build"
SNIXEMBED_BIN="$HOME/.local/bin/snixembed"
SNIXEMBED_PATCH="$SNIXEMBED_BUILD_DIR/snixembed-tray.patch"

if [[ -x "$SNIXEMBED_BIN" ]]; then
  log "snixembed (patched) already installed"
else
  info "snixembed patched build not found at $SNIXEMBED_BIN"
  info "The pacman snixembed renders tray icons oversized (Equibop bug)."
  info "Build and install the patched snixembed from git? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    for builddep in vala libdbusmenu-gtk3 gtk3; do
      check_installed "$builddep" || { err "missing build dep: $builddep (sudo pacman -S $builddep)"; break; }
    done
    if [[ ! -d "$SNIXEMBED_BUILD_DIR/.git" ]]; then
      info "Cloning snixembed source into $SNIXEMBED_BUILD_DIR ..."
      if ! git clone --quiet "$SNIXEMBED_REPO_URL" "$SNIXEMBED_BUILD_DIR"; then
        err "Failed to clone snixembed source"
      fi
    else
      git -C "$SNIXEMBED_BUILD_DIR" pull --ff-only --quiet || true
    fi
    cat > "$SNIXEMBED_PATCH" <<'SNIX_PATCH'
--- a/src/proxyicon.vala
+++ b/src/proxyicon.vala
@@ -134,7 +134,7 @@ class ProxyIcon : Object {
         uint8[] data = new uint8[ pixmap.width * pixmap.height * 4 ];
 
         // Convert from ARGB to RGBA
-        for (int i = 0; i < data.length; i += 3) {
+        for (int i = 0; i < data.length; i += 4) {
             data[i] = pixmap.data[i + 1];
             data[i + 1] = pixmap.data[i + 2];
             data[i + 2] = pixmap.data[i + 3];
@@ -148,13 +148,30 @@ class ProxyIcon : Object {
     Gdk.Pixbuf? scale_pixbuf(Gdk.Pixbuf pixbuf) {
         if (pixbuf == null || icon.get_size() <= 0) return pixbuf;
         if (pixbuf.get_height() == 0 || pixbuf.get_width() == 0) return null;
-        if (pixbuf.get_height() == icon.get_size()) return pixbuf;
 
-        // read the image height and use it to calculate the width
-        var height = icon.get_size();
-        var width = pixbuf.get_width() * height / pixbuf.get_height();
-
-        return pixbuf.scale_simple(width, height, Gdk.InterpType.BILINEAR);
+        var slot = icon.get_size();
+        // Render SNI icons at a uniform content size with transparent padding
+        // so they match the visual footprint of direct GTK XEmbed tray icons
+        // (which draw ~14-16px glyphs inside their 24px slot).
+        var content = slot >= 24 ? 16 : (slot * 2 / 3);
+        var w = pixbuf.get_width();
+        var h = pixbuf.get_height();
+        var scale = (double)content / (w > h ? w : h);
+        var new_w = (int)(w * scale);
+        var new_h = (int)(h * scale);
+        if (new_w <= 0 || new_h <= 0) return pixbuf;
+        if (new_w == w && new_h == h) return pixbuf;
+
+        var scaled = pixbuf.scale_simple(new_w, new_h, Gdk.InterpType.BILINEAR);
+
+        // Center the scaled icon on a transparent slot-sized canvas.
+        var canvas = new Gdk.Pixbuf(Gdk.Colorspace.RGB, true, 8, slot, slot);
+        canvas.fill(0);
+        var ox = (slot - new_w) / 2;
+        var oy = (slot - new_h) / 2;
+        scaled.composite(canvas, ox, oy, new_w, new_h, ox, oy,
+                1.0, 1.0, Gdk.InterpType.BILINEAR, 255);
+        return canvas;
     }
SNIX_PATCH
    if ( cd "$SNIXEMBED_BUILD_DIR" \
         && git apply --check "$SNIXEMBED_PATCH" \
        && git apply "$SNIXEMBED_PATCH" \
        && make ); then
      install -Dm755 "$SNIXEMBED_BUILD_DIR/snixembed" "$SNIXEMBED_BIN"
      log "snixembed (patched) installed to $SNIXEMBED_BIN"
      info "Restart tray apps (kill snixembed; equibop will re-register)"
    else
      err "snixembed patched build failed"
    fi
  fi
fi

# ─── 4. ICON THEME ───
if ! ls /usr/share/icons/kora-pgrey* &>/dev/null 2>&1 \
   && ! ls ~/.local/share/icons/kora* &>/dev/null 2>&1; then
  warn "kora icon theme not found"
  if [[ -n "${AUR_HELPER:-}" ]]; then
    info "Install kora-icon-theme from AUR? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      $AUR_HELPER -S --needed kora-icon-theme
      log "kora icon theme installed"
    fi
  fi
else
  log "kora icon theme already installed"
fi

# ─── 5. CURSOR THEME (BIBATA) ───
# bibata-cursor-theme (https://aur.archlinux.org/packages/bibata-cursor-theme)
# ships 12 Xcursor themes to /usr/share/icons/ (Modern/Original ×
# Amber/Classic/Ice × Left/Right). WindowMaker itself has no Xcursor support
# (its frame/root cursors stay X11 core font cursors), but every client app
# gets the theme via Xcursor's default-theme file, whose highest-priority copy
# is ~/.local/share/icons/default/index.theme.
CURSOR_THEME="Bibata-Modern-Ice"

if [[ -n "${AUR_HELPER:-}" ]]; then
  if check_installed bibata-cursor-theme; then
    log "bibata-cursor-theme already installed"
  else
    warn "bibata-cursor-theme (Bibata cursor) not found"
    info "Install bibata-cursor-theme from AUR? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      $AUR_HELPER -S --needed bibata-cursor-theme
      log "bibata-cursor-theme installed"
    fi
  fi
fi

if [[ -f ~/.local/share/icons/default/index.theme ]] \
   && grep -q "Inherits=Bibata" ~/.local/share/icons/default/index.theme; then
  log "Cursor theme already set to Bibata"
else
  warn "Xcursor default theme is not Bibata"
  info "Set cursor theme to $CURSOR_THEME? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    mkdir -p ~/.local/share/icons/default
    printf '[Icon Theme]\nInherits=%s\n' "$CURSOR_THEME" \
      > ~/.local/share/icons/default/index.theme
    log "Cursor theme set to $CURSOR_THEME (restart X to apply)"
  fi
fi

# ─── 6. NERD FONTS ───
FONT_PKGS=(ttf-caskaydiacove-nerd ttf-firacode-nerd ttf-hack-nerd)

MISSING_FONTS=()
for pkg in "${FONT_PKGS[@]}"; do
  check_installed "$pkg" || MISSING_FONTS+=("$pkg")
done

if [[ ${#MISSING_FONTS[@]} -gt 0 ]]; then
  warn "Missing nerd fonts: ${MISSING_FONTS[*]}"
  info "Install missing fonts? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed "${MISSING_FONTS[@]}"
    log "Nerd fonts installed"
  fi
else
  log "All nerd fonts already installed"
fi

# ─── 7. SUDOERS for light ───
if command -v light &>/dev/null; then
  if sudo -n -u root light -G &>/dev/null 2>&1; then
    log "light already has sudo privileges"
  else
    if ! grep -q "^$USER ALL=(ALL) NOPASSWD: /usr/bin/light" /etc/sudoers 2>/dev/null; then
      warn "light needs sudoers rule for brightness control"
      info "Add sudoers rule for light? (y/n)"
      read -r yn || true
      if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
        echo "$USER ALL=(ALL) NOPASSWD: /usr/bin/light" | sudo tee -a /etc/sudoers.d/light >/dev/null
        sudo chmod 440 /etc/sudoers.d/light
        log "Sudoers rule added for light"
      fi
    fi
  fi
fi

# ─── 8. PYTHON PYWL ───
if check_installed python-pywal16; then
  log "python-pywal16 already installed"
else
  info "wal/pywal uses python-pywal16. Confirm installation? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed python-pywal16
    log "python-pywal16 installed"
  fi
fi

# ─── 9. MEDIA & TERMINAL FETCH ───
# ffmpeg and chafa come from the official extra repo.
MEDIA_PKGS=(
  ffmpeg chafa
)

MISSING_MEDIA=()
for pkg in "${MEDIA_PKGS[@]}"; do
  check_installed "$pkg" || MISSING_MEDIA+=("$pkg")
done

if [[ ${#MISSING_MEDIA[@]} -gt 0 ]]; then
  warn "Missing media packages: ${MISSING_MEDIA[*]}"
  info "Install media packages? (y/n)"
  read -r yn || true
  if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed "${MISSING_MEDIA[@]}"
    log "Media packages installed"
  fi
else
  log "All media packages already installed"
fi

# anifetch (https://github.com/Notenlish/anifetch) ships in the AUR as
# anifetch-cli — NOT "anifetch", which is an unrelated package.
if [[ -n "${AUR_HELPER:-}" ]]; then
  if check_installed anifetch-cli; then
    log "anifetch-cli already installed"
  else
    warn "anifetch-cli (animated terminal fetch) not found"
    info "Install anifetch-cli from AUR? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      $AUR_HELPER -S --needed anifetch-cli
      log "anifetch-cli installed"
    fi
  fi
fi

# ─── 10. LOCK SCREEN (BETTERLOCKSCREEN) ───
# betterlockscreen (https://github.com/betterlockscreen/betterlockscreen) ships
# in the AUR. keybinds.sh binds Mod4+Delete to `betterlockscreen -l blur`, so
# it needs to be installed for the lock shortcut to work. Uses i3lock + feh.
if [[ -n "${AUR_HELPER:-}" ]]; then
  if check_installed betterlockscreen; then
    log "betterlockscreen already installed"
  else
    warn "betterlockscreen (screen locker) not found"
    info "Install betterlockscreen from AUR? (y/n)"
    read -r yn || true
    if [[ "${yn:-}" =~ ^[Yy]$ ]]; then
      $AUR_HELPER -S --needed betterlockscreen
      log "betterlockscreen installed (set wallpaper with: betterlockscreen -u <image>)"
    fi
  fi
fi

# ─── 11. VERIFY WM CONFIG ───
info "Verifying WindowMaker config..."

CONFIG_FILES=(
  ~/GNUstep/Defaults/WindowMaker
  ~/GNUstep/Defaults/WMState
  ~/GNUstep/Defaults/WPrefs
  ~/GNUstep/Defaults/WMRootMenu
  ~/GNUstep/Defaults/WMWindowAttributes
  ~/GNUstep/Library/WindowMaker/autostart
)

missing_config=false
for f in "${CONFIG_FILES[@]}"; do
  if [[ -f "$f" ]]; then
    log "$f"
  else
    warn "$f not found"
    missing_config=true
  fi
done

if $missing_config; then
  info "Some config files missing. Run WindowMaker and configure via WPrefs"
fi

# ─── 12. SEARCH PATHS (ICON/PIXMAP) ───
# WPrefs -> Miscellaneous -> Search Path Configuration. Keeps the WindowMaker
# config's IconPath/PixmapPath lists populated with the system icon dirs. Note:
# WM icon lookup is FLAT (wfindfile joins path + filename, exact name), so these
# paths only resolve icon files placed directly inside them - the hicolor/
# adwaita theme trees are not traversed. /usr/share/icons is still worth listing
# for icons dropped flat there, matching stock WM defaults.
ensure_wm_search_path() {
  # Returns: 0 = present, 1 = added, 2 = could not add (block missing/malformed)
  local cfg="$1" key="$2" path="$3" rc
  awk -v k="$key" -v p="$path" '
    { status = 2 }
    $0 ~ "^  " k " = \\(" { seen = 1; inb = 1 }
    inb && index($0, "\"" p "\"") { found = 1 }
    inb && $0 ~ /\);/ {
      status = found ? 0 : (($0 ~ /^[[:space:]]*\);$/) ? 1 : 2)
      exit
    }
    END { exit status }
  ' "$cfg" 2>/dev/null
  rc=$?
  if [[ $rc -eq 0 ]]; then
    return 0
  elif [[ $rc -eq 2 ]]; then
    return 2
  fi
  awk -v k="$key" -v p="$path" '
    $0 ~ "^  " k " = \\(" { print; inb = 1; next }
    inb && !done && /^[[:space:]]*\);$/ {
      if (prev != "" && prev !~ /,$/) prev = prev ","
      if (prev != "") print prev
      print "    \"" p "\""
      print "  );"
      done = 1
      inb = 0
      next
    }
    inb && !done {
      if (prev != "") print prev
      prev = $0
      next
    }
    { print }
  ' "$cfg" > "$cfg.tmp"
  if ! grep -q "^  $key = (" "$cfg.tmp"; then
    rm -f "$cfg.tmp"
    return 2
  fi
  cat "$cfg.tmp" > "$cfg"
  rm -f "$cfg.tmp"
  return 1
}

WM_CONFIG=~/GNUstep/Defaults/WindowMaker
if [[ -f "$WM_CONFIG" ]]; then
  info "Checking icon/pixmap search paths in $WM_CONFIG..."
  wm_search_path_fixed=0
  icon_paths=(
    "$HOME/GNUstep/Library/Icons"
    "$HOME/GNUstep/Library/WindowMaker/Pixmaps"
    "$HOME/GNUstep/Library/WindowMaker/CachedPixmaps"
    "/usr/share/WindowMaker/Icons"
    "/usr/share/WindowMaker/Pixmaps"
    "/usr/share/pixmaps"
    "/usr/share/icons"
  )
  pixmap_paths=(
    "$HOME/GNUstep/Library/WindowMaker/Pixmaps"
    "$HOME/GNUstep/Library/WindowMaker/Backgrounds"
    "$HOME/GNUstep/Library/WindowMaker/CachedPixmaps"
    "/usr/share/WindowMaker/Pixmaps"
    "/usr/share/WindowMaker/Backgrounds"
    "/usr/share/pixmaps"
    "/usr/share/icons"
  )
  for key in IconPath PixmapPath; do
    if [[ "$key" = "IconPath" ]]; then
      required_paths=("${icon_paths[@]}")
    else
      required_paths=("${pixmap_paths[@]}")
    fi
    for p in "${required_paths[@]}"; do
      if ensure_wm_search_path "$WM_CONFIG" "$key" "$p"; then
        sp_rc=0
      else
        sp_rc=$?
      fi
      case $sp_rc in
        1) wm_search_path_fixed=1; warn "Added missing $key entry: $p" ;;
        2) wm_search_path_fixed=1; warn "$key block missing/malformed in $WM_CONFIG; could not add: $p" ;;
      esac
    done
  done
  if [[ $wm_search_path_fixed -eq 0 ]]; then
    log "Icon/pixmap search paths OK"
  fi
else
  warn "WindowMaker config not found; skipping search path check"
fi

# ─── 13. VERIFY SCRIPTS ───
info "Verifying scripts syntax..."
SCRIPT_DIR=~/GNUstep/scripts
script_errors=0
while IFS= read -r -d '' script; do
  if bash -n "$script" 2>/dev/null; then
    log "$(basename "$script")"
  else
    err "$(basename "$script") - syntax error"
    script_errors=$((script_errors + 1))
  fi
done < <(find "$SCRIPT_DIR" -maxdepth 1 -name '*.sh' -print0 2>/dev/null)

if [[ $script_errors -eq 0 ]]; then
  log "All scripts pass syntax check"
else
  warn "$script_errors script(s) have syntax errors"
fi

# ─── SUMMARY ───
echo ""
echo -e "${CYAN}══════════════════════════════════════${NC}"
echo -e "${CYAN}  Setup Complete${NC}"
echo -e "${CYAN}══════════════════════════════════════${NC}"
echo ""
log "Core packages: ${#CORE_PKGS[@]} checked, ${#MISSING_CORE[@]} missing"
log "WindowMaker: $wm_build_status"
log "Dockapps: ${#DOCKAPPS_PKGS[@]} checked"
log "Tray helpers: pasystray, snixembed (patched)"
log "Media/fetch: ffmpeg, chafa, anifetch-cli"
log "Lock screen: betterlockscreen (AUR)"
log "Cursor theme: bibata-cursor-theme ($CURSOR_THEME)"
log "Deploy: $deploy_status"
log "Scripts: $SCRIPT_DIR"
log "Config: ~/GNUstep/Defaults/"
log "Autostart: ~/GNUstep/Library/WindowMaker/autostart"
echo ""
info "Next steps:"
info "  - Run 'opencode' to start working"
info "  - Run 'WPrefs' from root menu to fine-tune WindowMaker"
info "  - Use wallpaper.sh to set wallpapers with pywal"
info "  - Edit ~/GNUstep/scripts/keybinds.sh to customize shortcuts"
echo ""
