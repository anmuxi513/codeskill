#!/usr/bin/env python3
"""Scan installed agent skills and emit data/skills.json for the Skills Hub site."""
from __future__ import annotations

import argparse
import datetime as _dt
import fnmatch
import html
import json
import re
from pathlib import Path

BT = chr(96)
FENCE = BT * 3

CATEGORY_RULES = [
    # ---- agency-agents 专家（按部门，必须排在最前，避免被通用关键词抢走） ----
    ("工程专家", "#0A84FF", ["agency-engineering-"]),
    ("GIS 专家", "#30D158", ["agency-gis-"]),
    ("营销专家", "#FF9500", ["agency-marketing-", "agency-paid-media-"]),
    ("设计专家", "#AF52DE", ["agency-design-"]),
    ("产品 · 项目", "#5856D6", ["agency-product-", "agency-project-management-", "agency-project-manager"]),
    ("销售 · 客户", "#FF2D55", ["agency-sales-", "agency-customer-", "agency-support-", "agency-accounts-payable", "agency-report-distribution", "agency-data-consolidation", "agency-retail-"]),
    ("安全 · 合规", "#FF3B30", ["agency-security-", "agency-data-privacy", "agency-legal-", "agency-esg-"]),
    ("财务 · 金融", "#34C759", ["agency-finance-", "agency-chief-financial", "agency-medical-billing", "agency-loan-officer"]),
    ("医疗 · 健康", "#5AC8FA", ["agency-healthcare-"]),
    ("游戏 · XR", "#BF5AF2", ["agency-game-", "agency-xr-", "agency-visionos", "agency-macos-spatial", "agency-technical-artist", "agency-level-designer", "agency-narrative-designer", "agency-economy-designer"]),
    ("研究 · 学术", "#8E8E93", ["agency-academic-", "agency-research-", "agency-zk-steward", "agency-grant-writer"]),
    ("人力 · 招聘", "#FF9F0A", ["agency-hr-", "agency-recruitment-", "agency-resume-", "agency-corporate-training"]),
    ("专业职能", "#64D2FF", ["agency-specialized-", "agency-lsp-index"]),
    ("运营 · 管理", "#FFD60A", ["agency-operations-", "agency-organizational-", "agency-change-management", "agency-business-strategist", "agency-automation-governance", "agency-agents-orchestrator", "agency-identity-graph", "agency-agentic-identity"]),
    ("行业 · 其他", "#A2845E", ["agency-government-", "agency-hospitality-", "agency-real-estate-", "agency-supply-chain-", "agency-study-abroad", "agency-language-translator", "agency-personal-growth", "agency-legal-client-intake"]),
    # ---- 原有分类 ----
    ("设计 · 前端", "#0071E3", ["ui-ux-pro-max", "3dviz-pro-max", "frontend-design", "web-design-guidelines", "shadcn-ui",
                          "liquid-glass", "glassmorphism", "apple-design", "diagram-design", "archify",
                          "design-system", "design-workflow", "ui-styling", "ui-prototype", "banner-design",
                          "brand", "slides", "saas-design-spec", "saas-components", "imagegen", "design"]),
    ("架构 · 后端", "#8E8E93", ["architecture-patterns", "hexagonal architecture", "clean architecture",
                          "architecture-scan", "db-optimizer", "rag-pipeline", "openai-docs", "prompt-engineer"]),
    ("部署 · 交付", "#5856D6", ["deploy-", "build-prod-package", "aadmin-prod-package", "badmin-prod-package"]),
    ("测试 · 质量", "#30B0C7", ["e2e-testing", "verification-before-completion", "qa-review", "review-agent", "gis-qa", "agency-testing-"]),
    ("开发流程", "#34C759", ["brainstorming", "writing-plans", "executing-plans", "test-driven-development",
                          "systematic-debugging", "requesting-code-review", "receiving-code-review",
                          "using-git-worktrees", "finishing-a-development-branch", "using-superpowers",
                          "dispatching-parallel-agents", "subagent-driven-development", "planning-with-files-zh",
                          "file-placement-rules"]),
    ("技能管理", "#AF52DE", ["find-skills", "findskills", "skill-creator", "writing-skills", "diagnosing-superpowers",
                          "skill-installer"]),
    ("办公文档", "#FF9500", ["office"]),
    ("环境 · 运维", "#FF2D55", ["computer-use", "diagnose-windows-sandbox-acl", "git-auto-sync", "craft-anything",
                          "create-statusline", "paseo"]),
    # ---- 游戏 / 三维 / 视觉（2026-12 全量汇总新增） ----
    ("游戏引擎", "#FF2D55", ["godot-", "unity-", "unreal-", "roblox-", "bevy-", "defold-", "love2d",
                          "phaser-", "pixijs", "ebitengine", "pygame", "threejs-",
                          "performance-optimization"]),
    ("游戏设计", "#FF9500", ["game-", "genre-", "fps-shooter", "roguelike", "rpg", "platformer",
                          "tower-defense", "puzzle", "survival-crafting", "card-game", "visual-novel",
                          "level-design", "save-systems", "input-systems", "physics-", "camera-systems",
                          "audio-design", "dialogue-systems", "ai-behavior-trees", "procedural-gen",
                          "prototype-fast", "itch-publish", "steam-publish", "collision-proxy"]),
    ("3D · 视觉", "#0071E3", ["blender-", "sculpting", "rigging", "retopology", "uv-workflow",
                          "texture-workflow", "materials", "lighting", "rendering", "lookdev", "compositing",
                          "vfx-fx", "cloth-sim", "hair-groom", "hard-surface", "procedural-modeling",
                          "geometry-nodes", "scene-assembly", "set-dressing", "character-", "creature-",
                          "environment-artist", "prop-artist", "vehicle-artist", "vegetation-artist",
                          "asset-optimization", "lod-pipeline", "export-pipeline", "animation",
                          "camera-cinematography", "archviz"]),
    ("视觉风格", "#FF375F", ["-style", "-mood", "-worlds", "aesthetics", "visual-console-eras",
                          "cosmic-eldritch-horror", "neon-retrofuturism"]),
    ("Cesium · GIS", "#30D158", ["cesiumjs", "gis-", "amap", "web-gis", "highway-3d-scene", "saas-map3d"]),
    ("数据可视化", "#64D2FF", ["data-viz", "saas-charts", "3dviz-pro-max", "tracer-tickets"]),
]
FALLBACK = ("其他", "#94A3B8")

# 工具类判定：内置工具 + 自带可执行脚本/CLI 的工具型技能
TOOL_NAMES = {
    "skill-installer", "findskills", "computer-use", "craft-anything",
    "paseo", "paseo-advisor", "paseo-committee", "paseo-handoff",
    "paseo-help", "paseo-plugin", "openai-docs",
}
TOOL_DIR_MARKERS = ("bin", "cli")


def kind_of(name, scope, skill_dir):
    """三类：tool（工具）/ project（项目专属）/ skill（技能）。"""
    if scope == "builtin":
        return "tool"
    low = name.lower()
    if low in TOOL_NAMES or low.startswith("paseo-"):
        return "tool"
    if skill_dir is not None:
        if any((skill_dir / m).is_dir() for m in TOOL_DIR_MARKERS):
            return "tool"
    if scope == "project":
        return "project"
    return "skill"


def _match(key, text, name):
    """key 以 - 结尾按前缀/词首匹配，否则按子串匹配。"""
    if key.endswith("-"):
        return name.startswith(key) or (" " + key) in (" " + name)
    return key in text


def classify(name, description):
    low_name = name.lower()
    low_all = (name + " " + description).lower()
    # 先按技能名判定，避免描述里的通用词误伤
    for label, color, keys in CATEGORY_RULES:
        for key in keys:
            if _match(key, low_name, low_name):
                return label, color
    # 名字无法判定时再看描述
    for label, color, keys in CATEGORY_RULES:
        for key in keys:
            if key.endswith("-"):
                continue
            if key in low_all:
                return label, color
    return FALLBACK


def join_value(parts):
    text = " ".join(p.strip() for p in parts if p.strip())
    if len(text) >= 2 and text[0] == text[-1] and text[0] in "\"'":
        text = text[1:-1]
    text = text.replace('\\"', '"')
    return re.sub(r"\s+", " ", text).strip()


def parse_frontmatter(text):
    if not text.startswith("---"):
        return {}, text
    end = text.find("\n---", 3)
    if end == -1:
        return {}, text
    head = text[3:end]
    body = text[end + 4:].lstrip("\n")
    data = {}
    key = None
    buf = []
    for raw in head.splitlines():
        line = raw.rstrip()
        m = re.match(r"^([A-Za-z0-9_-]+)\s*:\s*(.*)$", line)
        if m:
            if key is not None:
                data[key] = join_value(buf)
            val = m.group(2).strip()
            if val in ("|", ">", "|-", ">-", "|+", ">+"):
                val = ""
            key, buf = m.group(1), [val]
        elif key is not None:
            buf.append(line.strip())
    if key is not None:
        data[key] = join_value(buf)
    return data, body


def fallback_description(body):
    for block in re.split(r"\n\s*\n", body):
        block = block.strip()
        if not block or block.startswith("#") or block.startswith("|") or block.startswith(FENCE):
            continue
        text = re.sub(r"[*_]", "", block)
        text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
        return re.sub(r"\s+", " ", text).strip()[:400]
    return ""


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(BT + r"([^" + BT + r"]+)" + BT, r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![*\w])\*([^*\n]+)\*(?!\*)", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)",
                  r'<a href="\2" target="_blank" rel="noreferrer noopener">\1</a>', text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", r'<a href="\2">\1</a>', text)
    return text


def split_row(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def dedent_fences(text):
    """拉平缩进在列表项里的代码围栏，避免被当成段落吞进列表。"""
    out = []
    in_fence = False
    indent = ""
    for line in text.split("\n"):
        if not in_fence:
            m = re.match(r"^(\s{1,3})(`{3,}|~{3,})(.*)$", line)
            if m:
                indent = m.group(1)
                out.append(m.group(2) + m.group(3))
                in_fence = True
                continue
            out.append(line)
        else:
            stripped = line.strip()
            if stripped.startswith("```") or stripped.startswith("~~~"):
                out.append(stripped)
                in_fence = False
                continue
            if line.startswith(indent):
                out.append(line[len(indent):])
            else:
                out.append(line)
    return "\n".join(out)


def md_to_html(text):
    text = dedent_fences(text.replace("\r\n", "\n"))
    lines = text.split("\n")
    out = []
    i = 0
    n = len(lines)
    para = []

    def flush():
        if para:
            out.append("<p>" + inline(" ".join(p.strip() for p in para)) + "</p>")
            para.clear()

    while i < n:
        line = lines[i]
        stripped = line.strip()

        if stripped.startswith(FENCE):
            flush()
            lang = stripped[3:].strip()
            i += 1
            code = []
            while i < n and not lines[i].strip().startswith(FENCE):
                code.append(lines[i])
                i += 1
            i += 1
            cls = ' class="language-%s"' % html.escape(lang) if lang else ""
            out.append("<pre><code%s>%s</code></pre>" % (cls, html.escape("\n".join(code))))
            continue

        if not stripped:
            flush()
            i += 1
            continue

        m = re.match(r"^(#{1,6})\s+(.*)$", stripped)
        if m:
            flush()
            level = len(m.group(1))
            out.append("<h%d>%s</h%d>" % (level, inline(m.group(2)), level))
            i += 1
            continue

        if re.match(r"^(-{3,}|\*{3,}|_{3,})$", stripped):
            flush()
            out.append("<hr>")
            i += 1
            continue

        if (stripped.startswith("|") and i + 1 < n
                and re.match(r"^\|?[\s:|-]+\|?$", lines[i + 1].strip())
                and "-" in lines[i + 1]):
            flush()
            header = split_row(stripped)
            i += 2
            rows = []
            while i < n and lines[i].strip().startswith("|"):
                rows.append(split_row(lines[i].strip()))
                i += 1
            thead = "".join("<th>%s</th>" % inline(c) for c in header)
            body = "".join("<tr>" + "".join("<td>%s</td>" % inline(c) for c in row) + "</tr>" for row in rows)
            out.append('<div class="table-wrap"><table><thead><tr>%s</tr></thead><tbody>%s</tbody></table></div>' % (thead, body))
            continue

        if stripped.startswith(">"):
            flush()
            quote = []
            while i < n and lines[i].strip().startswith(">"):
                quote.append(lines[i].strip().lstrip(">").strip())
                i += 1
            out.append("<blockquote>%s</blockquote>" % inline(" ".join(q for q in quote if q)))
            continue

        if re.match(r"^([-*+])\s+", stripped):
            flush()
            items = []
            while i < n and re.match(r"^([-*+])\s+", lines[i].strip()):
                item = re.sub(r"^([-*+])\s+", "", lines[i].strip())
                i += 1
                while (i < n and lines[i].startswith("  ") and lines[i].strip()
                       and not re.match(r"^([-*+])\s+", lines[i].strip())):
                    item += " " + lines[i].strip()
                    i += 1
                items.append("<li>%s</li>" % inline(item))
            out.append("<ul>%s</ul>" % "".join(items))
            continue

        if re.match(r"^\d+[.)]\s+", stripped):
            flush()
            items = []
            m0 = re.match(r"^(\d+)", stripped)
            start_no = int(m0.group(1)) if m0 else 1
            while i < n and re.match(r"^\d+[.)]\s+", lines[i].strip()):
                item = re.sub(r"^\d+[.)]\s+", "", lines[i].strip())
                i += 1
                while (i < n and lines[i].startswith("  ") and lines[i].strip()
                       and not re.match(r"^\d+[.)]\s+", lines[i].strip())
                       and not re.match(r"^([-*+])\s+", lines[i].strip())):
                    item += " " + lines[i].strip()
                    i += 1
                items.append("<li>%s</li>" % inline(item))
            attr = ' start="%d"' % start_no if start_no != 1 else ""
            out.append("<ol%s>%s</ol>" % (attr, "".join(items)))
            continue

        para.append(stripped)
        i += 1

    flush()
    return "\n".join(out)


def find_skill_dirs(root):
    found = []
    if not root or not root.exists():
        return found
    if (root / "SKILL.md").exists():
        return [root]
    for child in sorted(root.iterdir(), key=lambda p: p.name.lower()):
        if child.is_dir() and (child / "SKILL.md").exists():
            found.append(child)
    return found


SKIP_NAMES = {"__pycache__", ".DS_Store", ".git"}


def is_noise(p):
    return any(part in SKIP_NAMES for part in p.parts) or p.suffix == ".pyc"


def dir_stats(path):
    files = 0
    size = 0
    for p in path.rglob("*"):
        if p.is_file() and not is_noise(p):
            files += 1
            try:
                size += p.stat().st_size
            except OSError:
                pass
    return files, round(size / 1024 / 1024, 2)


def list_files(base, sub, limit=40):
    target = base / sub
    if not target.is_dir():
        return []
    names = []
    for p in sorted(target.iterdir(), key=lambda x: x.name.lower()):
        if p.name in SKIP_NAMES:
            continue
        names.append(p.name + ("/" if p.is_dir() else ""))
        if len(names) >= limit:
            break
    return names


def load_copy(path):
    if not path or not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return data.get("copies", {}) if isinstance(data, dict) else {}


def load_exclude(path):
    """读取排除名单（glob 模式），用于跳过含敏感信息的技能。"""
    if not path or not path.exists():
        return []
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return []
    if not isinstance(data, dict):
        return []
    return [p.strip() for p in data.get("exclude", []) if isinstance(p, str) and p.strip()]


def is_excluded(name, patterns):
    return any(fnmatch.fnmatchcase(name, p) for p in patterns)


def load_examples(path):
    """读取技能效果示例（按技能名索引），供前端详情页展示。"""
    if not path or not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    if not isinstance(data, dict):
        return {}
    skills = data.get("skills", {})
    return skills if isinstance(skills, dict) else {}


def fallback_title(name, description):
    text = description.split(".")[0].strip()
    if len(text) > 16 or not text:
        return name
    return text


def _mtime_iso(path):
    try:
        ts = path.stat().st_mtime
    except OSError:
        return ""
    return _dt.datetime.fromtimestamp(ts).astimezone().isoformat(timespec="seconds")


def load_lock(path):
    if not path or not path.exists():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return data.get("skills", {}) if isinstance(data, dict) else {}


def build_skill(skill_dir, scope, lock, key, copies, exclude_patterns=None):
    raw = (skill_dir / "SKILL.md").read_text(encoding="utf-8", errors="replace")
    meta, body = parse_frontmatter(raw)
    name = (meta.get("name") or skill_dir.name).strip()
    if is_excluded(name, exclude_patterns or []):
        return None
    description = (meta.get("description") or "").strip() or fallback_description(body)
    files, size_mb = dir_stats(skill_dir)
    entry = lock.get(key) or lock.get(name) or {}
    category, color = classify(name, description)
    zh = copies.get(name) or {}
    return {
        "name": name,
        "title": zh.get("title") or fallback_title(name, description),
        "blurb": zh.get("blurb") or description,
        "description": description,
        "scope": scope,
        "kind": kind_of(name, scope, skill_dir),
        "category": category,
        "categoryColor": color,
        "source": entry.get("source") or "",
        "sourceUrl": entry.get("sourceUrl") or "",
        "commit": (entry.get("commit") or "")[:10],
        "installedAt": entry.get("installedAt") or entry.get("updatedAt") or _mtime_iso(skill_dir / "SKILL.md"),
        "path": skill_dir.name,
        "files": files,
        "sizeMb": size_mb,
        "scripts": list_files(skill_dir, "scripts"),
        "references": len(list_files(skill_dir, "references", 999)),
        "templates": len(list_files(skill_dir, "templates", 999)),
        "hasData": (skill_dir / "data").is_dir(),
        "contentHtml": md_to_html(body),
        "license": meta.get("license") or "",
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--global-root", type=Path)
    ap.add_argument("--project-root", type=Path)
    ap.add_argument("--global-lock", type=Path)
    ap.add_argument("--project-lock", type=Path)
    ap.add_argument("--builtin", type=Path)
    ap.add_argument("--copy-file", type=Path)
    ap.add_argument("--exclude-file", type=Path)
    ap.add_argument("--examples-file", type=Path)
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args()

    skills = []
    skipped = []
    global_lock = load_lock(args.global_lock)
    project_lock = load_lock(args.project_lock)
    copies = load_copy(args.copy_file)
    exclude_patterns = load_exclude(args.exclude_file)
    examples = load_examples(args.examples_file)

    for d in find_skill_dirs(args.global_root) if args.global_root else []:
        skill = build_skill(d, "global", global_lock, d.name, copies, exclude_patterns)
        if skill is None:
            skipped.append(d.name)
        else:
            skills.append(skill)
    for d in find_skill_dirs(args.project_root) if args.project_root else []:
        skill = build_skill(d, "project", project_lock, d.name, copies, exclude_patterns)
        if skill is None:
            skipped.append(d.name)
        else:
            skills.append(skill)

    if args.builtin and args.builtin.exists():
        for item in json.loads(args.builtin.read_text(encoding="utf-8")):
            if is_excluded(item["name"], exclude_patterns):
                skipped.append(item["name"])
                continue
            category, color = classify(item["name"], item.get("description", ""))
            zh = copies.get(item["name"]) or {}
            skills.append({
                "name": item["name"],
                "title": zh.get("title") or fallback_title(item["name"], item.get("description", "")),
                "blurb": zh.get("blurb") or item.get("description", ""),
                "description": item.get("description", ""),
                "scope": "builtin",
                "kind": "tool",
                "category": item.get("category") or category,
                "categoryColor": item.get("color") or color,
                "source": "dsh 内置",
                "sourceUrl": "", "commit": "", "installedAt": "",
                "path": "", "files": 0, "sizeMb": 0,
                "scripts": [], "references": 0, "templates": 0, "hasData": False,
                "contentHtml": "<p>" + html.escape(item.get("detail") or item.get("description", "")) + "</p>",
                "license": "",
            })

    seen = set()
    unique = []
    for s in skills:
        k = (s["name"], s["scope"])
        if k in seen:
            continue
        seen.add(k)
        unique.append(s)
    unique.sort(key=lambda s: (s["scope"] != "global", s["category"], s["name"].lower()))

    for s in unique:
        item = examples.get(s["name"])
        if isinstance(item, dict) and item.get("items"):
            s["examples"] = item

    cats = {}
    for s in unique:
        c = cats.setdefault(s["category"], {"key": s["category"], "color": s["categoryColor"], "count": 0})
        c["count"] += 1

    # 中文化检查：每个技能都应在 data/copy.zh.json 里有 title + blurb
    missing_zh = [s["name"] for s in unique if not (copies.get(s["name"]) or {}).get("blurb")]

    stats = {
        "total": len(unique),
        "global": sum(1 for s in unique if s["scope"] == "global"),
        "project": sum(1 for s in unique if s["scope"] == "project"),
        "builtin": sum(1 for s in unique if s["scope"] == "builtin"),
        "tool": sum(1 for s in unique if s["kind"] == "tool"),
        "kindProject": sum(1 for s in unique if s["kind"] == "project"),
        "skill": sum(1 for s in unique if s["kind"] == "skill"),
        "files": sum(s["files"] for s in unique),
        "sizeMb": round(sum(s["sizeMb"] for s in unique), 2),
        "sources": len({s["source"] for s in unique if s["source"]}),
        "categories": len(cats),
        "excluded": len(set(skipped)),
        "zhMissing": len(missing_zh),
    }
    payload = {
        "generatedAt": _dt.datetime.now().astimezone().isoformat(timespec="seconds"),
        "stats": stats,
        "categories": sorted(cats.values(), key=lambda c: (-c["count"], c["key"])),
        "skills": unique,
    }
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
    if skipped:
        print("excluded %d skill(s): %s" % (len(skipped), ", ".join(sorted(set(skipped)))))
    if missing_zh:
        print("未中文化 %d 个（请在 data/copy.zh.json 补 title + blurb）：%s"
              % (len(missing_zh), ", ".join(sorted(missing_zh)[:15]) + (" ..." if len(missing_zh) > 15 else "")))
    print("wrote %s :: %s" % (args.out, stats))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
