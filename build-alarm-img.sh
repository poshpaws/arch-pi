#!/usr/bin/env bash
# Build an Arch Linux ARM (aarch64) SD card image for Raspberry Pi 4.
# Run as root on an x86_64 Arch Linux host/VM. No SD card needed.
# Packages are installed inside the image via qemu-user-static + arch-chroot,
# so the image's own aarch64 pacman runs with signature checks and hooks.
#
# Usage: sudo ./build-alarm-img.sh [image-size] [output-file]
#   image-size   default 4G (root partition grows to fill the card on first boot)
#   output-file  default alarm-rpi4.img (plus alarm-rpi4.img.zst)
#
# Environment:
#   NEW_USER         user to create, in wheel with sudo   (default archuser)
#   AUTHORIZED_KEYS  public keys for NEW_USER             (default ./authorized_keys next to script)
#   COMPRESS         1 = also write <output-file>.zst     (default 1)
#   ZSTD_LEVEL       zstd compression level               (default 19)
set -euo pipefail

readonly IMG_SIZE="${1:-4G}"
readonly IMG_FILE="${2:-alarm-rpi4.img}"
readonly BOOT_SIZE_MIB=512
readonly TARBALL="ArchLinuxARM-rpi-aarch64-latest.tar.gz"
# os.archlinuxarm.org has no HTTPS; authenticity comes from the detached PGP
# signature, checked against the Arch Linux ARM Build System key committed in
# keys/ and pinned here (fingerprint published at
# https://archlinuxarm.org/about/package-signing).
readonly BASE_URL="http://os.archlinuxarm.org/os"
readonly BUILD_KEY_FPR="68B3537F39A313B3E574D06777193F152BDBE6A6"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly NEW_USER="${NEW_USER:-archuser}"
readonly AUTH_KEYS="${AUTHORIZED_KEYS:-$SCRIPT_DIR/authorized_keys}"
readonly BUILD_KEY_FILE="$SCRIPT_DIR/keys/archlinuxarm-build-system.asc"
readonly COMPRESS="${COMPRESS:-1}"
readonly ZSTD_LEVEL="${ZSTD_LEVEL:-19}"
# python: required on the managed host for Ansible modules.
readonly EXTRA_PKGS=(sudo cloud-guest-utils python)
readonly WORK_DIR="$(mktemp -d)"
readonly ROOT="$WORK_DIR/root"
LOOP_DEV=""
PASSWORD_HASH=""

cleanup() {
    local rc=$?
    set +e
    if [[ $rc -ne 0 ]]; then
        echo "BUILD FAILED (exit $rc): $IMG_FILE is incomplete and was not compressed. See the error above." >&2
    fi
    mountpoint -q "$WORK_DIR/bootpart" && umount "$WORK_DIR/bootpart"
    mountpoint -q "$ROOT/boot" && umount "$ROOT/boot"
    mountpoint -q "$ROOT" && umount "$ROOT"
    [[ -n "$LOOP_DEV" ]] && losetup -d "$LOOP_DEV"
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

die() { echo "Error: $*" >&2; exit 1; }

in_chroot() { arch-chroot "$ROOT" "$@"; }

check_prereqs() {
    [[ $EUID -eq 0 ]] || die "run as root (sudo)."
    [[ -s "$AUTH_KEYS" ]] || die "authorized_keys not found at $AUTH_KEYS (set AUTHORIZED_KEYS)."
    [[ -s "$BUILD_KEY_FILE" ]] || die "signing key not found at $BUILD_KEY_FILE."
    [[ "$NEW_USER" =~ ^[a-z_][a-z0-9_-]*$ ]] || die "invalid user name '$NEW_USER'."
}

# Ask up front so the long build then runs unattended. Only the SHA-512
# crypt hash is kept; it is fed to chpasswd -e on stdin, never on a cmdline.
prompt_password() {
    local pw1 pw2
    while true; do
        read -rsp "Password for $NEW_USER and root: " pw1; echo
        read -rsp "Repeat: " pw2; echo
        [[ -n "$pw1" && "$pw1" == "$pw2" ]] && break
        echo "Empty or mismatched, try again." >&2
    done
    PASSWORD_HASH="$(printf '%s' "$pw1" | openssl passwd -6 -stdin)"
}

install_deps() {
    pacman -S --needed --noconfirm dosfstools e2fsprogs libarchive util-linux curl \
        uboot-tools arch-install-scripts qemu-user-static qemu-user-static-binfmt openssl zstd gnupg
}

# qemu-user-static-binfmt registers aarch64 with the F (fix-binary) flag,
# so the emulator works inside the chroot without being copied in.
setup_binfmt() {
    local entry=/proc/sys/fs/binfmt_misc/qemu-aarch64
    [[ -e "$entry" ]] || systemctl restart systemd-binfmt
    [[ -e "$entry" ]] || die "qemu-aarch64 binfmt not registered."
}

# Verify $TARBALL against $TARBALL.sig with gpgv, trusting only the pinned
# build key. The key file's own fingerprint is checked first, so a swapped key
# file is rejected too.
verify_tarball() {
    local gnupg keyring fpr
    gnupg="$WORK_DIR/gnupg"; keyring="$gnupg/build-key.gpg"
    install -d -m700 "$gnupg"
    fpr="$(gpg --homedir "$gnupg" --batch --with-colons --show-keys "$BUILD_KEY_FILE" 2>/dev/null \
        | awk -F: '$1=="fpr"{print $10; exit}')"
    [[ "$fpr" == "$BUILD_KEY_FPR" ]] || die "signing key file fingerprint '$fpr' does not match pin."
    gpg --homedir "$gnupg" --batch --dearmor -o "$keyring" "$BUILD_KEY_FILE"
    gpgv --homedir "$gnupg" --keyring "$keyring" --status-fd 1 "$TARBALL.sig" "$TARBALL" 2>/dev/null \
        | grep -qE "^\[GNUPG:\] VALIDSIG .* ${BUILD_KEY_FPR}\$"
}

fetch_tarball() {
    curl -fsSL -o "$TARBALL.sig" "$BASE_URL/$TARBALL.sig"
    if [[ -f "$TARBALL" ]] && verify_tarball; then
        echo "Cached $TARBALL: signature OK."
        return
    fi
    rm -f "$TARBALL"
    curl -fL -o "$TARBALL" "$BASE_URL/$TARBALL"
    verify_tarball || die "$TARBALL: PGP signature check FAILED (tampered or incomplete download)."
    echo "$TARBALL: signature OK (key $BUILD_KEY_FPR)."
}

create_image() {
    rm -f "$IMG_FILE"
    # The image holds password hashes and authorized_keys: owner-only from
    # the start (not via umask, which would affect files inside the image).
    install -m600 /dev/null "$IMG_FILE"
    truncate -s "$IMG_SIZE" "$IMG_FILE"
    sfdisk "$IMG_FILE" <<EOF
label: dos
start=2048, size=${BOOT_SIZE_MIB}MiB, type=c
type=83
EOF
    LOOP_DEV="$(losetup -fP --show "$IMG_FILE")"
    udevadm settle || true
    mkfs.vfat -F32 -n BOOT "${LOOP_DEV}p1"
    mkfs.ext4 -F -L ROOT "${LOOP_DEV}p2"
}

populate_image() {
    mkdir -p "$ROOT"
    mount "${LOOP_DEV}p2" "$ROOT"
    # Extract onto ext4 first (bsdtar keeps xattrs/capabilities; GNU tar may not),
    # then move /boot contents onto the FAT partition, as the official guide does.
    bsdtar -xpf "$TARBALL" -C "$ROOT"
    mkdir -p "$WORK_DIR/bootpart"
    mount "${LOOP_DEV}p1" "$WORK_DIR/bootpart"
    mv "$ROOT/boot/"* "$WORK_DIR/bootpart/"
    umount "$WORK_DIR/bootpart"
    mount "${LOOP_DEV}p1" "$ROOT/boot"
    sync
}

# pacman 7 sandboxes downloads with Landlock, which qemu-user may not support.
pacman_sandbox_flag() {
    if in_chroot pacman -S --help 2>/dev/null | grep -q -- '--disable-sandbox'; then
        echo "--disable-sandbox"
    fi
}

# Full -Syu, not just -S: installing new packages against an old tarball
# is a partial upgrade (e.g. current sudo needs libssl.so=4).
install_packages() {
    local sandbox
    in_chroot pacman-key --init
    in_chroot pacman-key --populate archlinuxarm
    sandbox="$(pacman_sandbox_flag)"
    # shellcheck disable=SC2086 # $sandbox is empty or one flag
    in_chroot pacman -Syu --noconfirm --needed $sandbox "${EXTRA_PKGS[@]}"
    in_chroot pacman -Scc --noconfirm
    # gpg-agent started by pacman-key would keep the root fs busy.
    in_chroot gpgconf --homedir /etc/pacman.d/gnupg --kill all || true
}

setup_sudo() {
    local dropin="$ROOT/etc/sudoers.d/10-wheel"
    grep -qE '^[@#]includedir /etc/sudoers.d' "$ROOT/etc/sudoers" \
        || echo '@includedir /etc/sudoers.d' >> "$ROOT/etc/sudoers"
    install -Dm440 /dev/stdin "$dropin" <<<'%wheel ALL=(ALL:ALL) ALL'
    in_chroot visudo -cf /etc/sudoers
}

create_user() {
    local home="/home/$NEW_USER"
    in_chroot id "$NEW_USER" &>/dev/null \
        || in_chroot useradd -m -U -G wheel -s /bin/bash "$NEW_USER"
    in_chroot usermod -aG wheel "$NEW_USER"
    install -d -m700 "$ROOT$home/.ssh"
    install -m600 "$AUTH_KEYS" "$ROOT$home/.ssh/authorized_keys"
    in_chroot chown -R "$NEW_USER:$NEW_USER" "$home/.ssh"
}

# Same password for NEW_USER and root (replaces ALARM's default root/root).
set_passwords() {
    printf '%s:%s\n' "$NEW_USER" "$PASSWORD_HASH" root "$PASSWORD_HASH" \
        | in_chroot chpasswd -e
}

# ALARM ships alarm/alarm. Lock password, expire account (blocks SSH key
# logins too) and set nologin shell. Kept rather than deleted so its UID
# isn't reused by a later user and inherits stray files.
disable_default_user() {
    in_chroot id alarm &>/dev/null || return 0
    in_chroot usermod -L -e 1 -s /usr/bin/nologin alarm
}

# SSH: keys only. sshd uses the first value it sees for each option, so the
# Include must sit at the top of sshd_config and the drop-in sorts early.
# KbdInteractiveAuthentication off too, or PAM can still prompt for a password.
harden_sshd() {
    local conf="$ROOT/etc/ssh/sshd_config"
    grep -qE '^Include /etc/ssh/sshd_config\.d/\*\.conf' "$conf" \
        || sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' "$conf"
    install -Dm644 /dev/stdin "$ROOT/etc/ssh/sshd_config.d/01-keys-only.conf" <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
    # Validate with a throwaway host key; real keys are generated on first boot
    # so each Pi gets its own. Must be one arch-chroot call: each call mounts a
    # fresh tmpfs on /tmp, so the key would vanish between calls.
    in_chroot sh -c 'k="$(mktemp -d)/key" && ssh-keygen -q -t ed25519 -N "" -f "$k" && sshd -t -h "$k"'
}

# First-boot oneshot: grow root partition + ext4 to fill the card, once.
# Marker file in /var/lib stops it re-running; delete marker to run again.
install_grow_service() {
    install -Dm755 /dev/stdin "$ROOT/usr/local/sbin/grow-rootfs" <<'EOF'
#!/bin/bash
set -euo pipefail
root_dev="$(findmnt -no SOURCE /)"
disk="/dev/$(lsblk -no PKNAME "$root_dev")"
part="$(cat "/sys/class/block/${root_dev##*/}/partition")"
rc=0
growpart "$disk" "$part" || rc=$?
# growpart exits 1 with NOCHANGE when partition already fills the disk.
[[ $rc -le 1 ]] || exit "$rc"
resize2fs "$root_dev"
EOF
    install -Dm644 /dev/stdin "$ROOT/etc/systemd/system/grow-rootfs.service" <<'EOF'
[Unit]
Description=Grow root partition and filesystem to fill the SD card
After=local-fs.target
ConditionPathExists=!/var/lib/grow-rootfs.done

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/grow-rootfs
ExecStartPost=/usr/bin/touch /var/lib/grow-rootfs.done

[Install]
WantedBy=multi-user.target
EOF
    in_chroot systemctl enable grow-rootfs.service
}

# Point fstab /boot entry and the kernel root= at this image's own PARTUUIDs,
# so boot never depends on mmcblk0 vs mmcblk1 naming.
fix_fstab() {
    local boot_uuid="$1" fstab="$ROOT/etc/fstab"
    sed -i -E '/[[:space:]]\/boot[[:space:]]/d' "$fstab"
    echo "PARTUUID=$boot_uuid  /boot  vfat  defaults,nofail  0  0" >> "$fstab"
    echo "--- fstab ---"; cat "$fstab"
}

# Firmware boot (linux-rpi): root= lives in cmdline.txt.
fix_cmdline() {
    local root_uuid="$1" cmdline="$ROOT/boot/cmdline.txt"
    sed -i -E "s#root=[^ ]+#root=PARTUUID=$root_uuid#" "$cmdline"
    echo "--- cmdline.txt ---"; cat "$cmdline"
}

# U-Boot boot (mainline kernel): root= lives in boot.txt, compiled to boot.scr.
fix_uboot_script() {
    local root_uuid="$1" boot="$ROOT/boot"
    sed -i -E "s#root=[^ ]+#root=PARTUUID=$root_uuid#" "$boot/boot.txt"
    mkimage -A arm -O linux -T script -C none -n "U-Boot boot script" \
        -d "$boot/boot.txt" "$boot/boot.scr"
    echo "--- boot.txt ---"; cat "$boot/boot.txt"
}

# Runs after install_packages so a kernel/bootloader upgrade can't
# overwrite the root= edits.
fix_boot_refs() {
    local boot_uuid root_uuid boot="$ROOT/boot"
    boot_uuid="$(blkid -s PARTUUID -o value "${LOOP_DEV}p1")"
    root_uuid="$(blkid -s PARTUUID -o value "${LOOP_DEV}p2")"
    echo "--- /boot contents ---"; ls -la "$boot"
    fix_fstab "$boot_uuid"
    if [[ -f "$boot/boot.txt" ]]; then
        fix_uboot_script "$root_uuid"
    elif [[ -f "$boot/cmdline.txt" ]]; then
        fix_cmdline "$root_uuid"
    else
        echo "No boot.txt or cmdline.txt found; root= left unchanged." >&2
    fi
}

# Discard freed blocks (deleted package cache etc.) so they read back as
# zeros/holes in the image file and compress to nothing.
trim_image() {
    sync
    fstrim -v "$ROOT/boot" || true
    fstrim -v "$ROOT" || true
}

compress_image() {
    [[ "$COMPRESS" == "1" ]] || return 0
    zstd -T0 "-$ZSTD_LEVEL" -f "$IMG_FILE" -o "$IMG_FILE.zst"
    chmod 600 "$IMG_FILE.zst"
    chown "${SUDO_UID:-0}:${SUDO_GID:-0}" "$IMG_FILE.zst"
    echo "Compressed: $(realpath "$IMG_FILE.zst")"
}

main() {
    check_prereqs
    prompt_password
    install_deps
    setup_binfmt
    fetch_tarball
    create_image
    populate_image
    install_packages
    setup_sudo
    create_user
    set_passwords
    disable_default_user
    harden_sshd
    install_grow_service
    fix_boot_refs
    trim_image
    cleanup
    trap - EXIT
    chown "${SUDO_UID:-0}:${SUDO_GID:-0}" "$IMG_FILE"
    echo "Done: $(realpath "$IMG_FILE")"
    compress_image
}

main "$@"
