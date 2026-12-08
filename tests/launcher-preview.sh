#!/usr/bin/env bash
# Preview the dock's app launcher from this checkout, without installing it.
#
#   tests/launcher-preview.sh            open it in a window
#   tests/launcher-preview.sh --light    light palette (approximate)
#   tests/launcher-preview.sh --flat     folders turned off, as before
#   tests/launcher-preview.sh --shots=DIR   save screenshots to DIR and quit
#
# The folders and search come from this system's KMenu and KRunner. Clicking an
# app really launches it; nothing is saved to the panel's settings.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Qt 6's tools only: Fedora's plain /usr/bin/qml is not Qt 6's.
QML="$(command -v qml-qt6 || true)"
if [[ -z "$QML" && -x /usr/lib64/qt6/bin/qml ]]; then QML=/usr/lib64/qt6/bin/qml; fi
if [[ -z "$QML" ]]; then
  echo "Qt 6's qml tool is missing: sudo dnf install qt6-qtdeclarative-devel" >&2
  exit 1
fi
args=()
for arg in "$@"; do
  case "$arg" in
    --shots=*)
      dir="${arg#--shots=}"; mkdir -p "$dir"
      dir="$(cd "$dir" && pwd)"
      export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
      # Offscreen loads no platform theme; ask for KDE's so icons resolve.
      export QT_QPA_PLATFORMTHEME="${QT_QPA_PLATFORMTHEME:-kde}"
      args+=("--shots=$dir") ;;
    --light|--flat) args+=("$arg") ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done
export QT_LOGGING_RULES="${QT_LOGGING_RULES:-qml.info=true;js.info=true}"
exec "$QML" "$ROOT/tests/launcher-preview.qml" -- "${args[@]}"
