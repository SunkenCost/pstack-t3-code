#!/usr/bin/env python3
"""Validate pstack-t3-code repository integrity, skill frontmatter, links, and privacy."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

FORBIDDEN_PATTERNS = [
    (re.compile(r"C:\\Users\\Eduplay|C:/Users/Eduplay", re.I), "local Windows username path"),
    (re.compile(r"xiexiexienila@outlook\.com", re.I), "personal email"),
    (re.compile(r"gho_[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,}"), "API/OAuth token"),
    (re.compile(r"ac0a3dfd6dddb20962cecff6ee5fe65e19d3923be20e52c5ab52ff877f7e4c32"), "machine-specific Antigravity profile hash"),
]


def parse_frontmatter(text: str) -> dict[str, str] | None:
    m = re.match(r"^---\r?\n(.*?)\r?\n---\r?\n", text, re.S)
    if not m:
        return None
    fields: dict[str, str] = {}
    current_key: str | None = None
    for line in m.group(1).splitlines():
        if re.match(r"^[A-Za-z0-9_-]+\s*:", line):
            k, v = line.split(":", 1)
            current_key = k.strip()
            fields[current_key] = v.strip()
        elif current_key and line.startswith((" ", "\t")):
            fields[current_key] = (fields[current_key] + " " + line.strip()).strip()
    return fields


def main() -> int:
    errors: list[str] = []

    # 1. Required root files
    for rel in [
        "LICENSE",
        "README.md",
        "README.zh-CN.md",
        "UPSTREAM.json",
        "adapter/t3-code.md",
        "templates/pstack-models.example.md",
        "install.ps1",
        "install.sh",
    ]:
        if not (REPO_ROOT / rel).is_file():
            errors.append(f"Missing required file: {rel}")

    # 2. Adapter mirror matches canonical adapter
    a1 = (REPO_ROOT / "adapter" / "t3-code.md").read_text(encoding="utf-8")
    a2_path = REPO_ROOT / "skills" / "poteto-mode" / "references" / "t3-code-adapter.md"
    if not a2_path.is_file():
        errors.append("Missing mirrored adapter at skills/poteto-mode/references/t3-code-adapter.md")
    elif a2_path.read_text(encoding="utf-8") != a1:
        errors.append("skills/poteto-mode/references/t3-code-adapter.md is out of sync with adapter/t3-code.md")

    # 3. Validate top-level skills
    skills_dir = REPO_ROOT / "skills"
    top_skills = sorted(p for p in skills_dir.iterdir() if p.is_dir())
    expected_top = [
        "poteto-mode",
        "pstack-arena",
        "pstack-correct",
        "pstack-in-your-own-words",
        "pstack-interrogate",
        "pstack-setup",
        "pstack-sharpen",
        "pstack-unslop",
    ]
    actual_names = [p.name for p in top_skills]
    if actual_names != expected_top:
        errors.append(f"Top-level skills mismatch: expected {expected_top}, got {actual_names}")

    for sk in top_skills:
        md = sk / "SKILL.md"
        if not md.is_file():
            errors.append(f"Missing SKILL.md in {sk}")
            continue
        raw = md.read_text(encoding="utf-8")
        fm = parse_frontmatter(raw)
        if not fm:
            errors.append(f"Missing YAML frontmatter in {md}")
            continue
        if fm.get("name") != sk.name:
            errors.append(f"Frontmatter name mismatch in {md}: expected {sk.name}, got {fm.get('name')}")
        if not fm.get("description"):
            errors.append(f"Missing description in {md}")
        if "disable-model-invocation" in fm:
            errors.append(f"Cursor-only disable-model-invocation left in {md}")

    # 4. Validate bundled playbooks, principles, auxiliary skills, and agents
    poteto = skills_dir / "poteto-mode"
    playbooks = list((poteto / "playbooks").glob("*.md"))
    principles = list((poteto / "references" / "principles").glob("principle-*/SKILL.md"))
    aux_skills = list((poteto / "references" / "skills").glob("*/SKILL.md"))
    if len(playbooks) != 22:
        errors.append(f"Expected 22 playbooks, found {len(playbooks)}")
    if len(principles) != 24:
        errors.append(f"Expected 24 principles, found {len(principles)}")
    if len(aux_skills) != 28:
        errors.append(f"Expected 28 auxiliary skills, found {len(aux_skills)}")
    for req in ["worker.md", "agents/poteto-agent.md", "agents/comment-sicko.md"]:
        if not (poteto / req).is_file():
            errors.append(f"Missing {req} inside poteto-mode")

    # 5. Validate relative file references in our authored markdown files
    authored_mds = [
        REPO_ROOT / "README.md",
        REPO_ROOT / "README.zh-CN.md",
        REPO_ROOT / "adapter" / "t3-code.md",
        *(sk / "SKILL.md" for sk in top_skills),
        poteto / "worker.md",
        poteto / "agents" / "poteto-agent.md",
    ]
    link_re = re.compile(r"\]\((\.\.?/[^)#]+)\)")
    for md in authored_mds:
        if not md.is_file():
            continue
        text = md.read_text(encoding="utf-8")
        for target in link_re.findall(text):
            if "<" in target or ">" in target:
                continue
            resolved = (md.parent / target).resolve()
            if not resolved.exists():
                errors.append(f"Broken relative link in {md.relative_to(REPO_ROOT)}: {target}")

    # 6. Scan entire repo for leaked personal paths/emails/tokens
    for f in REPO_ROOT.rglob("*"):
        if not f.is_file() or ".git" in f.parts:
            continue
        if f.resolve() == Path(__file__).resolve():
            continue
        try:
            content = f.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for pat, label in FORBIDDEN_PATTERNS:
            if pat.search(content):
                errors.append(f"Leaked {label} in {f.relative_to(REPO_ROOT)}")

    # 7. Validate UPSTREAM.json parses cleanly
    try:
        meta = json.loads((REPO_ROOT / "UPSTREAM.json").read_text(encoding="utf-8"))
        if not meta.get("upstream_commit"):
            errors.append("UPSTREAM.json missing upstream_commit")
    except Exception as exc:
        errors.append(f"Invalid UPSTREAM.json: {exc}")

    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print(" -", e)
        return 1

    print(
        f"VALIDATION PASSED: {len(top_skills)} top-level skills, "
        f"{len(playbooks)} playbooks, {len(principles)} principles, "
        f"{len(aux_skills)} bundled auxiliary skills, 0 broken links, 0 privacy leaks."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
