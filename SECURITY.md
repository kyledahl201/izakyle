# Security

Izakyle runs a small Python hook on every Claude Code event, so a bug here
could matter. Thank you for looking.

## Reporting a problem

Please report security problems privately, using GitHub's
**[Report a vulnerability](https://github.com/kyledahl201/izakyle/security/advisories/new)**
form on this repo, not in a public issue. Include what you found, how to
reproduce it, and which release you tested.

## What's in scope

- Code execution or injection through hook input, tmux, window addresses, or
  the state file
- Data leaving your machine, or being readable by other users
- Anything the installer could do to damage `~/.claude/settings.json`

## How it's built to be safe

- Commands run with argument lists, never through a shell; the ones it
  waits on have a timeout.
- Window addresses must be strict lowercase hex before they reach Hyprland.
- The hook stores no prompts or tool inputs, and makes no network calls.
- State is kept in a folder only you can read.
- The installer backs up `settings.json`, edits only its own entries, and
  swaps the new file in atomically.

## Supported versions

Only the latest release gets fixes.
