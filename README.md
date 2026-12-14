# Neovim configuration

## Requirements

- Bash
- Neovim 0.13.0 or newer

GNU Stow is not required.

## Deploy

```bash
./config.sh deploy
```

The script checks the installed Neovim version and creates these symlinks:

- `~/.config/nvim` -> `.config/nvim` (the full configuration directory)
- `~/.bashrc.d/set_editor.sh` -> `.bashrc.d/set_editor.sh`
- `~/.local/share/applications/nvim.desktop` -> `.local/share/applications/nvim.desktop`

Parent directories are created as needed, but are not symlinked. Existing files,
directories, or unrelated symlinks are never overwritten. Running `config.sh deploy`
again is safe.

## Remove

```bash
./config.sh remove
```

This removes only symlinks managed by the script. Parent directories and any
unmanaged files or symlinks are left untouched.
