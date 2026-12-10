#!/usr/bin/env bash
set -euo pipefail

# Install or uninstall pstack-t3-code skills for T3 Code (Antigravity, Codex, Claude, Agents).
# Usage:
#   ./install.sh [--target auto|antigravity|codex|claude|agents|all|/custom/dir] [--full] [--uninstall] [--dry-run]

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="${REPO_ROOT}/skills"
AUX_SRC="${SKILLS_SRC}/poteto-mode/references/skills"

TARGETS=()
FULL=0
UNINSTALL=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target|-t)
      IFS=',' read -ra PARTS <<< "$2"
      TARGETS+=("${PARTS[@]}")
      shift 2
      ;;
    --full)
      FULL=1
      shift
      ;;
    --uninstall)
      UNINSTALL=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--target auto|antigravity|codex|claude|agents|all|/path] [--full] [--uninstall] [--dry-run]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  TARGETS=("auto")
fi

resolve_target() {
  case "$1" in
    antigravity|cc-switch) echo "${HOME}/.cc-switch/skills" ;;
    gemini)                echo "${HOME}/.gemini/config/skills" ;;
    codex)                 echo "${HOME}/.codex/skills" ;;
    claude)                echo "${HOME}/.claude/skills" ;;
    agents)                echo "${HOME}/.agents/skills" ;;
    *)                     echo "$1" ;;
  esac
}

DEST_DIRS=()
add_unique() {
  local p="$1"
  for existing in "${DEST_DIRS[@]:-}"; do
    [[ "$existing" == "$p" ]] && return 0
  done
  DEST_DIRS+=("$p")
}

for t in "${TARGETS[@]}"; do
  if [[ "$t" == "auto" || "$t" == "all" ]]; then
    for candidate in "${HOME}/.cc-switch/skills" "${HOME}/.codex/skills" "${HOME}/.claude/skills" "${HOME}/.agents/skills"; do
      if [[ -d "$candidate" ]]; then
        add_unique "$candidate"
      fi
    done
    if [[ ${#DEST_DIRS[@]} -eq 0 ]]; then
      add_unique "${HOME}/.agents/skills"
    fi
  else
    add_unique "$(resolve_target "$t")"
  fi
done

echo "pstack-t3-code installer"
echo "Targets: ${DEST_DIRS[*]}"

adapt_aux_skill() {
  local md_file="$1"
  local new_name="$2"
  python3 - "$md_file" "$new_name" <<'PY'
import re, sys
from pathlib import Path
p = Path(sys.argv[1])
new_name = sys.argv[2]
raw = p.read_text(encoding="utf-8")
m = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n(.*)$", raw, re.S)
if not m:
    sys.exit(0)
kept = []
has_name = False
for line in m.group(1).splitlines():
    if re.match(r"^\s*(disable-model-invocation|icon|color)\s*:", line):
        continue
    if re.match(r"^\s*name\s*:", line):
        kept.append(f"name: {new_name}")
        has_name = True
    else:
        kept.append(line)
if not has_name:
    kept.insert(0, f"name: {new_name}")
p.write_text("---\n" + "\n".join(kept) + "\n---\n" + m.group(2), encoding="utf-8")
PY
}

for dest_root in "${DEST_DIRS[@]}"; do
  if [[ "$UNINSTALL" -eq 1 ]]; then
    [[ -d "$dest_root" ]] || continue
    for d in "${SKILLS_SRC}"/*; do
      name="$(basename "$d")"
      target="${dest_root}/${name}"
      if [[ -e "$target" ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
          echo "[DRY-RUN] Remove $target"
        else
          rm -rf "$target"
          echo "Removed $target"
        fi
      fi
    done
    for d in "${AUX_SRC}"/*; do
      name="pstack-$(basename "$d")"
      target="${dest_root}/${name}"
      if [[ -e "$target" ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
          echo "[DRY-RUN] Remove $target"
        else
          rm -rf "$target"
          echo "Removed $target"
        fi
      fi
    done
    continue
  fi

  [[ "$DRY_RUN" -eq 1 ]] || mkdir -p "$dest_root"
  count=0
  for d in "${SKILLS_SRC}"/*; do
    [[ -d "$d" ]] || continue
    name="$(basename "$d")"
    target="${dest_root}/${name}"
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[DRY-RUN] Install ${name} -> ${target}"
    else
      rm -rf "$target"
      cp -R "$d" "$target"
    fi
    count=$((count + 1))
  done

  if [[ "$FULL" -eq 1 ]]; then
    for d in "${AUX_SRC}"/*; do
      [[ -d "$d" ]] || continue
      name="pstack-$(basename "$d")"
      target="${dest_root}/${name}"
      if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[DRY-RUN] Install ${name} -> ${target}"
      else
        rm -rf "$target"
        cp -R "$d" "$target"
        if [[ -f "${target}/SKILL.md" ]]; then
          adapt_aux_skill "${target}/SKILL.md" "$name"
        fi
      fi
      count=$((count + 1))
    done
  fi

  echo "Installed ${count} skills into ${dest_root}"
done

if [[ "$UNINSTALL" -eq 0 ]]; then
  if [[ ! -f "${HOME}/.t3/pstack-models.md" ]]; then
    echo ""
    echo "Next step: open T3 Code and run 'pstack-setup' to detect your enabled providers and write ~/.t3/pstack-models.md"
  else
    echo ""
    echo "Existing model config preserved at ${HOME}/.t3/pstack-models.md"
  fi
fi
