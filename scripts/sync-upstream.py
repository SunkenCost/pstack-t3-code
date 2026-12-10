#!/usr/bin/env python3
"""Sync upstream cursor/plugins pstack assets into pstack-t3-code.

Copies unmodified upstream playbooks, principles, auxiliary skills, scripts,
and references into `skills/poteto-mode/` while preserving T3 Code adapted
top-level skills and recording the exact upstream commit SHA in UPSTREAM.json.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

UPSTREAM_REPO = "https://github.com/cursor/plugins.git"
TOP_LEVEL_ADAPTED = {
    "poteto-mode",
    "setup-pstack",
    "sharpen",
    "in-your-own-words",
    "interrogate",
    "arena",
    "correct",
    "unslop",
}


def copy_tree_filtered(src: Path, dst: Path, *, exclude_rel_prefixes: tuple[str, ...] = ()) -> int:
    count = 0
    if dst.exists():
        shutil.rmtree(dst)
    for item in sorted(src.rglob("*")):
        rel = item.relative_to(src).as_posix()
        if any(rel == pref or rel.startswith(pref + "/") for pref in exclude_rel_prefixes):
            continue
        target = dst / rel
        if item.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(item, target)
            count += 1
    return count


def sync_from_local(upstream_pstack: Path, repo_root: Path, upstream_sha: str) -> None:
    poteto_dir = repo_root / "skills" / "poteto-mode"
    poteto_dir.mkdir(parents=True, exist_ok=True)

    # 1. Playbooks (all 22 verbatim)
    n_playbooks = copy_tree_filtered(
        upstream_pstack / "skills" / "poteto-mode" / "playbooks",
        poteto_dir / "playbooks",
    )

    # 2. poteto-mode references (bugbot-triage.md) + T3 Code adapter mirror
    refs_dir = poteto_dir / "references"
    refs_dir.mkdir(parents=True, exist_ok=True)
    bugbot_src = upstream_pstack / "skills" / "poteto-mode" / "references" / "bugbot-triage.md"
    if bugbot_src.exists():
        shutil.copy2(bugbot_src, refs_dir / "bugbot-triage.md")
    adapter_src = repo_root / "adapter" / "t3-code.md"
    if adapter_src.exists():
        shutil.copy2(adapter_src, refs_dir / "t3-code-adapter.md")

    # 3. poteto-mode helper scripts
    n_scripts = copy_tree_filtered(
        upstream_pstack / "skills" / "poteto-mode" / "scripts",
        poteto_dir / "scripts",
    )

    # 4. Upstream comment-sicko agent verbatim (poteto-agent.md is adapted separately)
    agents_dir = poteto_dir / "agents"
    agents_dir.mkdir(parents=True, exist_ok=True)
    comment_sicko_src = upstream_pstack / "agents" / "comment-sicko.md"
    if comment_sicko_src.exists():
        shutil.copy2(comment_sicko_src, agents_dir / "comment-sicko.md")

    # 5. All 24 principle-* skills -> references/principles/
    principles_dst = refs_dir / "principles"
    if principles_dst.exists():
        shutil.rmtree(principles_dst)
    principles_dst.mkdir(parents=True, exist_ok=True)

    # 6. All remaining auxiliary skills -> references/skills/
    aux_dst = refs_dir / "skills"
    if aux_dst.exists():
        shutil.rmtree(aux_dst)
    aux_dst.mkdir(parents=True, exist_ok=True)

    n_principles = 0
    n_aux_skills = 0
    skills_src = upstream_pstack / "skills"
    for entry in sorted(skills_src.iterdir()):
        if not entry.is_dir():
            continue
        name = entry.name
        if name.startswith("principle-"):
            copy_tree_filtered(entry, principles_dst / name)
            n_principles += 1
        elif name not in TOP_LEVEL_ADAPTED:
            # Skip the 3MB test corpus inside statechart/scripts/test while keeping the full runtime tool
            excludes = ("scripts/test",) if name == "statechart" else ()
            copy_tree_filtered(entry, aux_dst / name, exclude_rel_prefixes=excludes)
            n_aux_skills += 1

    meta = {
        "upstream_repo": "https://github.com/cursor/plugins",
        "upstream_path": "pstack",
        "upstream_commit": upstream_sha,
        "synced_at_utc": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "counts": {
            "top_level_skills": len(TOP_LEVEL_ADAPTED),
            "playbooks": n_playbooks,
            "principles": n_principles,
            "bundled_auxiliary_skills": n_aux_skills,
            "poteto_mode_script_files": n_scripts,
        },
    }
    (repo_root / "UPSTREAM.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(meta, indent=2))


def main() -> None:
    parser = argparse.ArgumentParser(description="Sync upstream cursor/plugins pstack files.")
    parser.add_argument(
        "--upstream-dir",
        type=Path,
        default=None,
        help="Path to an existing local checkout of cursor/plugins (containing pstack/). If omitted, sparse-clones from GitHub.",
    )
    args = parser.parse_args()
    repo_root = Path(__file__).resolve().parent.parent

    if args.upstream_dir is not None:
        upstream_repo_dir = args.upstream_dir.resolve()
        sha = subprocess.check_output(
            ["git", "-C", str(upstream_repo_dir), "rev-parse", "HEAD"], text=True
        ).strip()
        sync_from_local(upstream_repo_dir / "pstack", repo_root, sha)
    else:
        with tempfile.TemporaryDirectory(prefix="pstack-sync-") as td:
            clone_dir = Path(td) / "plugins"
            subprocess.check_call(
                ["git", "clone", "--depth=1", "--filter=blob:none", "--sparse", UPSTREAM_REPO, str(clone_dir)]
            )
            subprocess.check_call(["git", "-C", str(clone_dir), "sparse-checkout", "set", "pstack"])
            sha = subprocess.check_output(
                ["git", "-C", str(clone_dir), "rev-parse", "HEAD"], text=True
            ).strip()
            sync_from_local(clone_dir / "pstack", repo_root, sha)


if __name__ == "__main__":
    main()
