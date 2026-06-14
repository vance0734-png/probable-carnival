#!/usr/bin/env bash
set -euo pipefail

APP_ID="probable-carnival"
APP_NAME="Probable Carnival"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
APP_DIR="$DATA_HOME/applications"
ICON_SOURCE="$PROJECT_ROOT/assets/icons/$APP_ID.svg"
DESKTOP_TEMPLATE="$PROJECT_ROOT/desktop/$APP_ID.desktop.in"
DESKTOP_FILE="$APP_DIR/$APP_ID.desktop"

escape_desktop_exec_arg() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//\$/\\\$}"
  value="${value//\`/\\\`}"
  printf '%s' "$value"
}

desktop_directory() {
  if [[ -n "${XDG_DESKTOP_DIR:-}" ]]; then
    printf '%s\n' "$XDG_DESKTOP_DIR"
    return 0
  fi

  local user_dirs="$HOME/.config/user-dirs.dirs"
  if [[ -f "$user_dirs" ]]; then
    local configured_dir
    configured_dir="$(sed -n 's/^XDG_DESKTOP_DIR=//p' "$user_dirs" | tr -d '"')"
    if [[ -n "$configured_dir" ]]; then
      configured_dir="${configured_dir/#\$HOME/$HOME}"
      printf '%s\n' "$configured_dir"
      return 0
    fi
  fi

  if [[ -d "$HOME/Desktop" ]]; then
    printf '%s\n' "$HOME/Desktop"
    return 0
  fi

  return 1
}

if [[ ! -f "$ICON_SOURCE" ]]; then
  printf 'Icon source not found: %s\n' "$ICON_SOURCE" >&2
  exit 1
fi

if [[ ! -f "$DESKTOP_TEMPLATE" ]]; then
  printf 'Desktop template not found: %s\n' "$DESKTOP_TEMPLATE" >&2
  exit 1
fi

mkdir -p "$ICON_DIR" "$APP_DIR"
install -m 0644 "$ICON_SOURCE" "$ICON_DIR/$APP_ID.svg"

project_root_arg="$(escape_desktop_exec_arg "$PROJECT_ROOT")"
desktop_contents="$(< "$DESKTOP_TEMPLATE")"
printf '%s\n' "${desktop_contents//@PROJECT_ROOT@/$project_root_arg}" > "$DESKTOP_FILE"
chmod 0644 "$DESKTOP_FILE"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
fi

if desktop_dir="$(desktop_directory)"; then
  if [[ -d "$desktop_dir" ]]; then
    desktop_shortcut="$desktop_dir/$APP_ID.desktop"
    install -m 0755 "$DESKTOP_FILE" "$desktop_shortcut"

    if command -v gio >/dev/null 2>&1; then
      gio set "$desktop_shortcut" metadata::trusted true >/dev/null 2>&1 || true
    fi

    printf 'Desktop shortcut installed: %s\n' "$desktop_shortcut"
  else
    printf 'Desktop directory does not exist, skipping desktop shortcut: %s\n' "$desktop_dir"
  fi
fi

printf '%s launcher installed: %s\n' "$APP_NAME" "$DESKTOP_FILE"
printf 'Icon installed: %s\n' "$ICON_DIR/$APP_ID.svg"
