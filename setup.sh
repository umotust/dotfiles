#!/bin/bash
set -euo pipefail

# Get the directory where this script resides
SCRIPT_DIR=$(cd "$(dirname "$0")" || exit; pwd)

usage() {
  cat <<'EOF'
Usage: setup.sh [--dry-run] [-h|--help]

Options:
  --dry-run  Show the commands that would be run without modifying files.
  -h, --help  Show this help message.
EOF
}

DRY_RUN=false

for arg in "$@"; do
  case "$arg" in
    --dry-run)
      DRY_RUN=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

# Set symlink options depending on the OS
case $(uname) in
  Darwin)
    LN_OPTS="-sv"
    ;;
  Linux)
    LN_OPTS="-sv --backup=numbered"
    ;;
  *)
    LN_OPTS="-sv"
    ;;
esac

# List of files/patterns to exclude from linking
EXCLUDES=(
  ".DS_Store"
  ".gitignore"
  ".pre-commit-config.yaml"
  ".secrets.baseline"
  "*.swp"
)

# Initialize the array for symlink target pairs
TARGETS=()

generate_abbreviations() {
  local aliases_file="${SCRIPT_DIR}/.aliases"
  local output_file="${SCRIPT_DIR}/.abbrs"
  local user_abbr_file="$HOME/.config/zsh-abbr/user-abbreviations"
  local temporary_file

  temporary_file=$(mktemp "${output_file}.XXXXXX")
  {
    printf '# Auto-generated from .aliases on %s\n' "$(date)"
    printf 'if [ ! -s "%s" ]; then\n' "$user_abbr_file"
    printf '%s\n' \
      'abbr --quiet -g g=git' \
      "abbr --quiet import-git-aliases -g --prefix 'git '"
    awk '
      /^[[:space:]]*#/ { next }
      /^[[:space:]]*alias[[:space:]]+/ {
        sub(/^[[:space:]]*alias[[:space:]]+/, "")
        name = $0
        sub(/=.*/, "", name)
        value = $0
        sub(/^[^=]*=/, "", value)
        print "abbr " name "=" value
      }
    ' "$aliases_file"
    printf 'fi\n'
  } > "$temporary_file"
  mv "$temporary_file" "$output_file"
}

if [ "$DRY_RUN" = true ]; then
  echo "[dry-run] Generate .abbrs from .aliases"
else
  echo "Generating .abbrs from .aliases..."
  generate_abbreviations
fi

# Process dotfiles in the script directory
for file in "${SCRIPT_DIR}"/.*; do
  [ -f "$file" ] || continue  # Skip if not a regular file
  FILE_BASENAME=$(basename -- "$file")

  # Skip files that match any exclude pattern
  for pattern in "${EXCLUDES[@]}"; do
    [[ "$FILE_BASENAME" == $pattern ]] && continue 2
  done

  # Add source:destination pair to TARGETS array
  TARGETS+=("$file:$HOME/$FILE_BASENAME")
done

# Handle NeoVim configuration directory
if [ -n "${XDG_CONFIG_HOME:-}" ]; then
  NVIM_HOME="${XDG_CONFIG_HOME}/nvim"
else
  NVIM_HOME="${HOME}/.config/nvim"
fi
if [ "$DRY_RUN" = true ]; then
  echo "[dry-run] mkdir -p \"$NVIM_HOME\""
else
  mkdir -p "$NVIM_HOME"
fi

# Add NeoVim config files to the TARGETS list
for item in init.lua lua; do
  SRC="$SCRIPT_DIR/$item"
  [ -e "$SRC" ] && TARGETS+=("$SRC:$NVIM_HOME/$item")
done

# Create symlinks
for pair in "${TARGETS[@]}"; do
  SRC="${pair%%:*}"
  DEST="${pair#*:}"

  # Skip if destination already points to the same file
  if [ -e "$DEST" ] && [ "$(realpath "$SRC")" == "$(realpath "$DEST" 2>/dev/null)" ]; then
    echo "skip: (same as target) $(basename "$DEST")"
    continue
  fi

  # Create the symbolic link
  if [ "$DRY_RUN" = true ]; then
    echo "[dry-run] ln ${LN_OPTS} \"$SRC\" \"$DEST\""
  else
    ln ${LN_OPTS} "$SRC" "$DEST"
  fi
done
