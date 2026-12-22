#!/usr/bin/env python3
"""Render Mono from the current Omarchy palette, or use the original theme."""
import json
import os
from pathlib import Path
import tempfile

root = Path(__file__).resolve().parent
palette = Path.home() / ".local/state/omarchy/current/theme/colors.toml"
base = (root / "mono-base.json").read_text()


def render():
    if not palette.is_file():
        return base
    import tomllib
    colors = tomllib.loads(palette.read_text())
    theme = json.loads(base)
    bg, fg = colors["background"], colors["foreground"]
    accent = colors.get("accent", fg)
    mode = colors.get("mode", "light" if palette.with_name("light.mode").exists() else "dark")

    def tint(value):
        # Map Mono's dark ramp onto the active background and foreground.
        weight = max(0, min(1, (int(value[1:3], 16) - 13) / 216))
        return "#" + "".join(
            f"{round(a + (b - a) * weight):02x}"
            for a, b in zip(bytes.fromhex(bg[1:]), bytes.fromhex(fg[1:]))
        )

    roles = {key: tint(value) for key, value in theme["colors"].items()}
    roles.update(accent=accent, accentForeground=bg, focus=accent,
                 terminalCursor=accent, terminalSelection=colors.get("selection", roles["terminalSelection"]))
    theme.update(canvas=bg, accent=accent, appearance=mode, colors=roles,
                 variants={"light": roles, "dark": roles})
    return json.dumps(theme, indent=2) + "\n"


if __name__ == "__main__":
    target = root / "themes/mono.json"
    data = render()
    if not target.exists() or target.read_text() != data:
        with tempfile.NamedTemporaryFile(mode="w", dir=target.parent, delete=False) as out:
            out.write(data)
        os.replace(out.name, target)
