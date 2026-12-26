# sure.sh

Device-specific shell alias templates with a portable POSIX installer (`sh`, `bash`, and `zsh`).

## Structure

```text
.
├── aliases/
│   ├── common.txt      # Shared diagnostics & SSH helpers (myalias, dfh, dus, duh, pingg, hosts, sshconfig)
│   ├── fedora.txt      # Fedora workstation aliases (down, doc, fclab, clab)
│   └── lab-server.txt  # Lab server aliases (shome)
└── setup.sh            # Interactive POSIX sh installer
```

## Usage

Run from anywhere using `sh`, `bash`, `zsh`, or directly:

```sh
sh setup.sh     # or: bash setup.sh | zsh setup.sh | ./setup.sh
```

Select one or more templates from the menu:
- Single number: `1`
- Multiple (space-separated): `1 2`
- All templates: `all`
- Cancel: `q`

`setup.sh` will:
1. Append missing aliases to `~/.aliases` (skips aliases that already exist, without duplicating comments).
2. Add `[ -f ~/.aliases ] && source ~/.aliases` to `~/.bashrc` and `~/.zshrc` (whichever exist and don't already source `.aliases`).

After running, reload your current shell:

```sh
source ~/.aliases
```

## Install Without Cloning

Download the archive into a temporary directory, run the installer, and clean up:

```sh
tmp=$(mktemp -d) && \
  curl -fsSL https://github.com/Suresh-inbit/sure.sh/archive/refs/heads/main.tar.gz | tar -xz -C "$tmp" && \
  sh "$tmp/sure.sh-main/setup.sh" && \
  rm -rf "$tmp"
```

Or append a single template directly:

```sh
curl -fsSL https://raw.githubusercontent.com/Suresh-inbit/sure.sh/main/aliases/common.txt >> ~/.aliases
```

## Adding a Template

Drop a new `<device>.txt` file into `aliases/` — `setup.sh` discovers `*.txt` files automatically.

## Options

| Variable | Default | Description |
| --- | --- | --- |
| `ALIAS_FILE` | `~/.aliases` | Target file to write aliases into |
| `RC_FILES` | `~/.bashrc ~/.zshrc` | Space-separated RC files to update with the `source` line |
