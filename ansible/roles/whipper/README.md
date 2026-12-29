# whipper

Sets up [whipper](https://github.com/whipper-team/whipper) for accurate CD
ripping to FLAC on Arch Linux ARM, with AccurateRip verification and
MusicBrainz tagging.

## What it does

1. Fails early if the `usb-storage` kernel module is blocked (the `cis_l1`
   role blocks it by default; USB optical drives need it).
2. Installs `whipper` and `python-pillow` (cover art).
3. Adds the rip user to the `optical` group (`/dev/sr*` and `/dev/sg*`).
4. Creates the output directory.
5. Sets whipper defaults in `~/.config/whipper/whipper.conf` key by key, so the
   `[drive:...]` sections whipper writes itself are preserved.
6. Installs `/usr/local/bin/whipper-drive-setup` for the one-off drive
   calibration.

## Variables

| Variable | Default | Description |
|---|---|---|
| `whipper_user` | `ansible_user` or `archuser` | User who rips; gets `optical` group and config |
| `whipper_user_home` | `/home/{{ whipper_user }}` | Home of that user |
| `whipper_output_directory` | `~/Music` | Where rips are written |
| `whipper_track_template` | `%A/%y - %d/%t - %n` | Track path; single `%`, the role escapes it |
| `whipper_disc_template` | `%A/%y - %d/%A - %d` | Disc files (cue, log, m3u) path |
| `whipper_rip_unknown` | `true` | Rip discs not in MusicBrainz |
| `whipper_cover_art` | `complete` | `file`, `embed`, `complete`, or `""` for none |
| `whipper_eject` | `success` | `never`, `failure`, `success`, `always` |
| `whipper_path_filter_posix` | `true` | Replace characters illegal on POSIX |
| `whipper_path_filter_vfat` | `false` | Also make names safe for FAT/exFAT/SMB |
| `whipper_musicbrainz_server` | `https://musicbrainz.org` | MusicBrainz server |
| `whipper_packages` | `[whipper, python-pillow]` | Packages installed |

Template codes: `%A` album artist, `%d` disc title, `%y` year, `%t` track
number, `%n` track title.

## Usage

```bash
ansible-playbook media.yml
```

Then on the Pi, once per CD drive:

```bash
# log out and back in first so the optical group applies
whipper-drive-setup        # needs a pressed (not CD-R) audio CD
whipper cd rip             # rip using the configured defaults
```

## Requirements

- `community.general` collection (`pacman`, `ini_file`).
- `usb-storage` not in `cis_l1_disabled_modules` (see `group_vars/pis.yml`).
