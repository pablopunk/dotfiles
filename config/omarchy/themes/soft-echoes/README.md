# Soft Echoes

# Installation Theme

Clone the theme into `~/custom-themes/soft-echoes` and link it (works from Bash,
Zsh and Fish):

```bash
mkdir -p ~/custom-themes ~/.config/omarchy/themes &&
git clone https://github.com/HANCORE-linux/omarchy-soft-echoes-theme.git ~/custom-themes/soft-echoes &&
ln -sT ~/custom-themes/soft-echoes ~/.config/omarchy/themes/soft-echoes &&
omarchy theme set soft-echoes
```

`omarchy theme update` skips linked themes. To update:

```bash
git -C ~/custom-themes/soft-echoes pull &&
omarchy theme set soft-echoes
```

<details>
<summary>Install with omarchy-theme-install</summary>

```bash
omarchy-theme-install https://github.com/HANCORE-linux/omarchy-soft-echoes-theme.git
```

A theme installed from a repo loses every `.lua` file and the terminal configs
(`alacritty.toml`, `foot.ini`, `ghostty.conf`, `kitty.conf`). Omarchy generates
its own versions from `colors.toml` instead, so the theme looks different:

- **Terminals:** ANSI 0 is the background colour, so text in that colour is
  invisible. The cursor is near-white instead of rose. Kitty loses three of its
  four tab bar colours.
- **Windows:** square corners and no shadow. The border colours stay.
- **Gum prompts:** grey instead of rose selections.

</details>

<details>
<summary>Enable Shell Plugins</summary>

The custom menu, OSD and notification plugins are optional. The menu replaces
the built-in overlay; it does not add a bar widget. Install the plugins as real
folders so Shibumi's plugin catalog can read them.

Copy the plugins (works from Bash, Zsh and Fish):

```bash
mkdir -p ~/.config/omarchy/plugins &&
cp -a ~/.config/omarchy/themes/soft-echoes/shell-plugins/. ~/.config/omarchy/plugins/ &&
omarchy-shell shell rescanPlugins &&
echo "Plugins copied. Run the activation commands below."
```

**Then activate them:** copying alone does not enable the plugins. Each enable
command prints `Enabled soft-echoes.…` on success.

```bash
omarchy plugin enable soft-echoes.menu &&
omarchy plugin enable soft-echoes.osd &&
omarchy plugin enable soft-echoes.notifications &&
omarchy restart shell
```

After a theme update, copy the plugins again and run `omarchy restart shell`.

</details>

<details>
<summary>Remove Shell Plugins</summary>

To restore Omarchy's built-in menu, OSD and notifications:

```bash
omarchy plugin disable soft-echoes.menu && omarchy plugin remove soft-echoes.menu --yes
omarchy plugin disable soft-echoes.osd && omarchy plugin remove soft-echoes.osd --yes
omarchy plugin disable soft-echoes.notifications && omarchy plugin remove soft-echoes.notifications --yes

omarchy restart shell
```

The original files in the theme folder are kept.

</details>

<img width="2560" alt="soft-echoes preview" src="preview.png" />

#### Wallpapers
<img width="2560" alt="soft-echoes wallpapers" src="preview-wallpapers.jpg" />

#### Quickshell-Bar
[LINK](https://github.com/HANCORE-linux/Shibumi-Shell)

#### Theme-Hook-Manager
[Link](https://github.com/OldJobobo/thpm)
