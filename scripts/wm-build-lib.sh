# Shared helpers for WindowMaker git builds.
# Sourced by setup-gnustep.sh and do-wmaker-rebuild.sh.

# The upstream NEWS declares this development line as 0.97.0, but the author
# has not yet bumped configure.ac's AC_INIT version (still 0.96.0). Patch the
# version at build time so `wmaker --version` reports 0.97.0 + commit + date.
# Must run from the build dir on a pristine checkout.
patch_wmaker_version() {
  local commit build_time src
  commit=$(git log -1 --format=%h 2>/dev/null) || true
  build_time=$(date '+%Y-%m-%d %H:%M:%S') || true

  # 1) Bump the version in configure.ac (affects config.h VERSION).
  if grep -q 'AC_INIT(\[WindowMaker\],\[0\.96\.0\]' configure.ac; then
    sed -i 's/AC_INIT(\[WindowMaker\],\[0\.96\.0\]/AC_INIT([WindowMaker],[0.97.0]/' configure.ac
    _wm_log "Patched configure.ac: 0.96.0 -> 0.97.0"
  fi

  # 2) Append commit + build time to the --version output in src/main.c.
  src="src/main.c"
  if grep -q 'printf("Window Maker %s\\n", VERSION);' "$src"; then
    sed -i \
      's|printf("Window Maker %s\\n", VERSION);|printf("Window Maker %s (commit %s, %s)\\n", VERSION, "'"$commit"'", "'"$build_time"'");|' \
      "$src"
    _wm_log "Patched src/main.c: --version shows commit $commit (built $build_time)"
  fi
}

# Log through setup-gnustep.sh's styled `log` when available, else plain echo.
_wm_log() {
  if declare -F log >/dev/null 2>&1; then
    log "$1"
  else
    echo "$1"
  fi
}
