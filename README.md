# TARDIS Current

Git-backed snapshot of the **current** TARDIS machine configuration. This is a
fresh history started after the 2026-12 reformat, separate from the older
`Tardis-backup` repository (which still holds the pre-reformat history on
GitHub, Rassilon and the Library's 8T drive).

## Usage

Refresh the snapshot and commit:

```sh
~/Tardis-Current/backup.sh
```

Commit and push to GitHub, the local mirror and (when mounted) the USB mirror:

```sh
~/Tardis-Current/backup.sh "update bar" --push
```

Or push the latest commit manually:

```sh
git -C ~/Tardis-Current push
```

## Remotes

- `origin` fetches from GitHub and pushes to GitHub and the local mirror
  (two `remote.origin.pushurl` entries).
- `local` is a bare mirror on this machine at
  `/home/doctor/backups/Tardis-Current.git`. Use `git push local` for a
  local-only push.
- `usb` is a bare mirror on the KINGSTON drive at
  `/run/media/doctor/KINGSTON/Tardis-Stuff/Tardis-Current.git`. It is pushed
  only when the drive is mounted; `backup.sh --push` handles this
  automatically.

## GitHub setup

The remote is:

```text
git@github.com:toddbailey59-dot/Tardis-Current.git
```

Pushes use the GitHub SSH key (`~/.ssh/id_ed25519`, configured in
`~/.ssh/config`). Commit author stays `newlife50 <newlife50@live.com>`.

A PAT is also stored at `~/.config/git/credentials` (mode `600`) for other
GitHub use. It cannot push to this repository, so keep the SSH remote for
backups. `set-github-token.sh` replaces the PAT if needed.
