#!/usr/bin/env python3
"""Build a Roblox place file (.rbxlx) from a game's Rojo project, without installing Rojo.

Usage:
    python3 tools/build_place.py games/<slug>            # writes games/<slug>/build/<slug>.rbxlx

Open the result in Roblox Studio (File > Open) and press Play. This covers the subset of Rojo
that our projects use: $path folders of .luau files, init.server/init.client/init scripts,
*.server.luau / *.client.luau / *.luau files, and simple bool/number/string $properties on
services. For live editing while Studio is open, use `rojo serve` instead.
"""

import json
import sys
from itertools import count
from pathlib import Path
from xml.sax.saxutils import escape

_ref = count()


def ref():
    return f"RBX{next(_ref)}"


def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def item(cls, name, children=(), source=None, props=None):
    lines = [f'<Item class="{cls}" referent="{ref()}"><Properties>']
    lines.append(f'<string name="Name">{escape(name)}</string>')
    if source is not None:
        lines.append(f'<ProtectedString name="Source">{cdata(source)}</ProtectedString>')
    for key, value in (props or {}).items():
        if isinstance(value, bool):
            lines.append(f'<bool name="{key}">{str(value).lower()}</bool>')
        elif isinstance(value, (int, float)):
            lines.append(f'<double name="{key}">{value}</double>')
        elif isinstance(value, str):
            lines.append(f'<string name="{key}">{escape(value)}</string>')
    lines.append("</Properties>")
    lines.extend(children)
    lines.append("</Item>")
    return "\n".join(lines)


SCRIPT_SUFFIXES = [(".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript"),
                   (".server.lua", "Script"), (".client.lua", "LocalScript"), (".lua", "ModuleScript")]


def script_kind(filename):
    for suffix, cls in SCRIPT_SUFFIXES:
        if filename.endswith(suffix):
            return filename[: -len(suffix)], cls
    return None, None


def from_path(path: Path, name: str):
    if path.is_file():
        base, cls = script_kind(path.name)
        return item(cls, name, source=path.read_text()) if cls else None
    init = None
    children = []
    for child in sorted(path.iterdir()):
        base, cls = script_kind(child.name) if child.is_file() else (child.name, None)
        if child.is_file() and base == "init":
            init = (cls, child.read_text())
            continue
        if child.is_dir() or cls:
            built = from_path(child, base)
            if built:
                children.append(built)
    if init:
        return item(init[0], name, children, source=init[1])
    return item("Folder", name, children)


# Containers that are their own class (not Folders) even though they sit inside a service.
BUILTIN_CONTAINERS = {"StarterPlayerScripts", "StarterCharacterScripts"}


def from_node(name, node, root: Path, is_service):
    if "$path" in node:
        return from_path(root / node["$path"], name)
    cls = node.get("$className", name if is_service or name in BUILTIN_CONTAINERS else "Folder")
    children = [from_node(k, v, root, False) for k, v in node.items() if not k.startswith("$")]
    return item(cls, name, [c for c in children if c], props=node.get("$properties"))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    game_dir = Path(sys.argv[1])
    project = json.loads((game_dir / "default.project.json").read_text())
    tree = project["tree"]
    services = [from_node(k, v, game_dir, True) for k, v in tree.items() if not k.startswith("$")]
    xml = '<roblox version="4">\n' + "\n".join(services) + "\n</roblox>\n"
    out = game_dir / "build" / f"{game_dir.name}.rbxlx"
    out.parent.mkdir(exist_ok=True)
    out.write_text(xml)
    print(out)


if __name__ == "__main__":
    main()
