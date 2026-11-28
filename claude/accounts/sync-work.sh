#!/usr/bin/env bash
# Builds ~/.claude-work from the personal ~/.claude base + work-only extras.
# Idempotent; run on every work launch by bin/claude.
set -euo pipefail

BASE=$HOME/.claude
WORK=$HOME/.claude-work
DOT=$HOME/dotfiles/claude/.claude
ACC=$HOME/dotfiles/claude/accounts

mkdir -p "$WORK/skills"

for item in CLAUDE.md agents commands hooks mods statusline.sh get-shit-done; do
  [ -e "$BASE/$item" ] && ln -sfn "$BASE/$item" "$WORK/$item"
done

jq -s '.[0] * .[1]' "$BASE/settings.json" "$ACC/work.overlay.json" > "$WORK/settings.json.tmp"
mv "$WORK/settings.json.tmp" "$WORK/settings.json"

excluded() {
  local name=$1 pat
  while IFS= read -r pat; do
    [[ -z $pat || $pat == \#* ]] && continue
    [[ $name == $pat ]] && return 0
  done < "$ACC/personal-only-skills.txt"
  return 1
}

find "$WORK/skills" -maxdepth 1 -type l -delete
for src in "$DOT/skills"/* "$DOT/skills-work"/*; do
  name=$(basename "$src")
  [[ $src == "$DOT/skills/"* ]] && excluded "$name" && continue
  ln -sfn "$src" "$WORK/skills/$name"
done
