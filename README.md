<div align="center">

# 一 二 三 四 五 六 七 八 九 十

### Izakyle · 居酒屋 for your agents

**A neon sign for your desktop with one lamp for each Claude Code agent.**<br>
Green while it works, red when it needs you. Click a lamp to jump to that agent.

<img src="docs/billboard.gif" alt="Izakyle: a neon sign of the numerals one to ten, some glowing green, some red, one pulsing" width="800">

![Omarchy](https://img.shields.io/badge/Omarchy-shell%20plugin-1e1e2e?style=flat-square)
![Hyprland](https://img.shields.io/badge/Hyprland-Lua%20config-58e1ff?style=flat-square)
![Claude Code](https://img.shields.io/badge/Claude%20Code-hooks-d97757?style=flat-square)
![Python](https://img.shields.io/badge/python-3-3776ab?style=flat-square)
![License: MIT](https://img.shields.io/badge/license-MIT-39ff88?style=flat-square)

</div>

---

When you run several Claude Code sessions at once, you end up alt-tabbing
through terminals to see which one is waiting on you. Izakyle puts that on
the wall instead. Like the lit sign outside an *izakaya*, the after-work bar,
it's a neon rooftop sign hung behind your windows,
with the numerals **一 to 十** bent in glass tubing. Each session you start
takes the next free numeral.

## Reading the sign

| Lamp | Meaning |
|:---:|---|
| 🟢 **Green** | The agent is working. |
| 🔴 **Red, pulsing** | It's at a gate: a permission prompt, a question, or a plan to review. |
| 🔴 **Red, steady** | It finished its turn and is waiting for your reply. |
| ⚫ **Dim glass** | The slot is free. |

The green (`#39ff88`) and red (`#e8101e`) differ a lot in brightness as well as
hue, so people with red-green color blindness can still tell them apart. A
gate also pulses, so you don't need color to spot it.

## What it does

- **Click a lit numeral** to jump to that agent's window, on any workspace.
  The pointer stays where it was.
- **Agents without a window come back.** If an agent is in a detached tmux
  session, or is a background session (`claude --bg`), clicking its numeral
  opens a new terminal on your current workspace with the agent in it.
  After that, clicks jump to that terminal.
- **Hover a numeral** for a readout card showing status, what the agent is
  doing or waiting on, the project, and how long it's been in that state.
- **Hotkeys:** <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>1</kbd>…<kbd>0</kbd> jumps to agent 一…十.
- **The 寿司屋 sushi-bar sign** hanging off the end is a button. It moves each
  agent's window to the workspace with its number (一 to 1, 二 to 2, …)
  without taking you along.
- **tmux aware.** An agent running in tmux is found through the terminal
  attached to it, and the right pane is selected when you arrive.
- **Only agents you can reach take a numeral.** Headless `claude -p` runs
  (scripts, CI, agents started by other agents) are left off the sign.
- **No stale lamps.** A numeral is tied to the Claude process and its start
  time, so a lamp goes dark when its session exits, and lamps from before a
  reboot never come back.

## Install

You need [Omarchy](https://omarchy.org) with its Quickshell bar, Hyprland,
[Claude Code](https://claude.com/claude-code), and Python 3. tmux is optional.

```bash
# 1. The plugin
git clone --branch v1.0.1 https://github.com/kyledahl201/izakyle \
  ~/.config/omarchy/plugins/kyledahl201.izakyle
omarchy bar put kyledahl201.izakyle --after omarchy.workspaces

# 2. The Claude Code hooks (backs up ~/.claude/settings.json first)
python3 ~/.config/omarchy/plugins/kyledahl201.izakyle/bin/install-hooks

# 3. Optional: the Super + Alt hotkeys
cat ~/.config/omarchy/plugins/kyledahl201.izakyle/extras/hypr-bindings.lua \
  >> ~/.config/hypr/bindings.lua
hyprctl reload && hyprctl configerrors

# 4. Load it
omarchy restart shell
```

Then start a Claude Code session and watch its lamp come on.

To update to a newer release later:

```bash
git -C ~/.config/omarchy/plugins/kyledahl201.izakyle fetch --tags
git -C ~/.config/omarchy/plugins/kyledahl201.izakyle checkout v1.0.1   # the new tag
python3 ~/.config/omarchy/plugins/kyledahl201.izakyle/bin/install-hooks
omarchy restart shell
```

> [!NOTE]
> The hotkeys take over <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>1</kbd>…<kbd>5</kbd>,
> which Omarchy uses for switching windows in a group. The snippet moves
> group switching to <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>1</kbd>…<kbd>5</kbd>.

### Uninstall

```bash
python3 ~/.config/omarchy/plugins/kyledahl201.izakyle/bin/install-hooks --remove
rm -rf ~/.config/omarchy/plugins/kyledahl201.izakyle ~/.local/state/izakyle
omarchy restart shell
```

If you added the hotkeys, delete the Izakyle block from
`~/.config/hypr/bindings.lua` too.

## How it works

```
 Claude Code session ──hook──▶ bin/billboard hook ──▶ ~/.local/state/izakyle/state.json
                                                                   │  (file watch)
                                                                   ▼
            click / hotkey ──▶ bin/billboard focus N ◀────── BarWidget.qml (the sign)
```

1. **Hooks.** Claude Code calls `bin/billboard hook` on `UserPromptSubmit`,
   `PreToolUse`, `PostToolUse`, `Notification`, `Stop` and `SessionEnd`. The
   helper walks up the process tree to the Claude process, claims a slot, and
   records the status. Hooks are built to stay out of Claude's way: any
   error is swallowed, a busy state file is skipped after a second rather
   than waited on, and the window lookup runs at most every 30 seconds.
2. **State.** One small JSON file, with a file lock around every change.
3. **The sign.** `BarWidget.qml` draws the sign on its own surface on the
   desktop's bottom layer, under every window like the wallpaper. It's
   turned a little in perspective, lit from inside, and casts a shadow on
   the wall. Each numeral is a path of bent tubing, not a font. In the bar
   itself there's only an invisible strip that takes the clicks and hovers,
   mapped through the same perspective.
4. **Finding windows.** Each agent's window is found from Hyprland's client
   list and the process tree, through a tmux client when the agent runs in
   tmux, or through a `claude attach` process when it's a background session.

| File | What it is |
|---|---|
| `BarWidget.qml` | The sign, the click/hover strip, and the hover card |
| `bin/billboard` | The hook, plus `focus N`, `arrange` and `sweep` |
| `bin/install-hooks` | Adds the hooks to `~/.claude/settings.json`; `--remove` takes them out |
| `extras/hypr-bindings.lua` | The hotkeys |
| `manifest.json`, `i18n/` | Omarchy plugin manifest and strings |

## Tuning

The sign was laid out on a 2880×1864 panel at scale 2 with the bar on top,
where it fills the strip between the workspace numbers and the notch. To fit
it to your screen, change these numbers near the top of `BarWidget.qml`:

| Property | Controls |
|---|---|
| `lead` | Gap after the workspace numbers |
| `cell` | Width of one numeral |
| `faceHeight` | Height of the sign face |
| `turn` | How far the sign is turned in perspective (degrees) |
| `green`, `red` | The two lamp colors |

QML edits show up after `omarchy restart shell`; reloading the plugin isn't enough.

## Privacy

Everything stays on your machine. The helper reads `/proc`, `hyprctl` and
`tmux`, and writes one state file. It makes no network calls and sends no
telemetry. The state file holds session ids, process ids, working
directories and a short status line for each agent, never your prompts or
tool inputs. It lives in a folder only you can read (`0700`, file `0600`),
and tmux sockets are trusted only in your own private tmux folder.

## Security

Installing Izakyle means its hook runs on every Claude Code event, so pin a
release (the install above clones the `v1.0.1` tag) and read changes before
you pull. To report a problem, see [SECURITY.md](SECURITY.md).

## Credits

Built for [Omarchy](https://omarchy.org) and
[Claude Code](https://claude.com/claude-code). This is an independent project,
not affiliated with Anthropic or the Omarchy project.

<div align="center">
<sub>MIT licensed · 看板 · Leave the lights on.</sub>
</div>
