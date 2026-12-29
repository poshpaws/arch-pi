# makemkv

Builds [MakeMKV](https://www.makemkv.com) from a **pinned AUR commit** and sets
it up for headless DVD and Blu-ray ripping to MKV (lossless remux; no
transcoding, which the Pi 4 is too slow for).

Depends on the `optical_drive` role (usb-storage check, `sg` module, `optical`
group).

## What it does

1. Installs build tools and the PKGBUILD's runtime dependencies with pacman,
   so `makepkg` runs as the user without `-s` and never needs sudo.
2. If `pacman -Q makemkv` is not `makemkv_version`: clones the AUR repo at
   `makemkv_aur_commit`, checks the PKGBUILD's pkgver/pkgrel match, builds as
   the locked `aurbuild` system user (`makepkg` verifies the pinned source sha256 sums) and installs the
   package. Takes roughly 10–30 minutes on a Pi 4.
3. Creates the output directory and `~/.MakeMKV` (0700).
4. Writes `app_Key` to `~/.MakeMKV/settings.conf` if `makemkv_app_key` is set
   (task output hidden with `no_log`).
5. Installs `/usr/local/bin/rip-video`.

## Variables

| Variable | Default | Description |
|---|---|---|
| `makemkv_user` | `ansible_user` or `archuser` | User who rips (owns `~/.MakeMKV`, output) |
| `makemkv_build_user` | `aurbuild` | Locked system user that runs `makepkg` |
| `makemkv_build_home` | `/var/lib/aurbuild` | Build user home (`0700`) |
| `makemkv_pkg_stage_dir` | `/var/cache/makemkv-pkg` | Root-only staging for the verified package |
| `makemkv_version` | `2.1.0-3` | Expected package version |
| `makemkv_aur_commit` | `473a08d…` | AUR commit reviewed for that version |
| `makemkv_build_timeout` | `5400` | Build time limit, seconds |
| `makemkv_output_directory` | `~/Videos` | Rip destination; use a USB disk |
| `makemkv_min_length_seconds` | `600` | Skip shorter titles |
| `makemkv_app_key` | `""` | Registration/beta key; keep in Ansible Vault |
| `makemkv_runtime_packages` | see defaults | PKGBUILD deps plus `libdvdcss`, `mkvtoolnix-cli` |

## Upgrading MakeMKV

1. Read the new PKGBUILD and diff at https://aur.archlinux.org/packages/makemkv.
2. Set `makemkv_version` and `makemkv_aur_commit`
   (`git ls-remote https://aur.archlinux.org/makemkv.git HEAD`).
3. Add any new `depends=` entries to `makemkv_runtime_packages`.
4. `ansible-playbook media.yml --tags makemkv`.

## Usage on the Pi

```bash
rip-video            # list titles, rip all >= 600 s
rip-video 0          # rip title 0 only
rip-video all 120    # rip all titles >= 120 s
```

## Notes

- Using MakeMKV means agreeing to its EULA:
  `/usr/share/licenses/makemkv/eula_en_linux.txt` (the AUR PKGBUILD marks it
  accepted at build time).
- DVD ripping is free. Blu-ray needs a key after a 30-day trial.
- Blu-ray drives need USB 3 and usually their own power supply.
- UHD Blu-ray needs a LibreDrive-compatible drive and firmware; out of scope.
