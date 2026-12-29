# Your First Pi: Build, Boot and Harden a Raspberry Pi 4

Learn how this project works by building an Arch Linux ARM image, booting a
Raspberry Pi 4 from it, and configuring it with Ansible.

**Time**: ~90 minutes (most of it waiting for the image build)

**Level**: Beginner

## What You'll Learn

By the end of this tutorial, you will:

- Build an SD card image with `build-alarm-img.sh`
- Write the image to a card and boot a Pi from it
- Set up an Ansible inventory for your Pi
- Run `site.yml` to set the hostname, keyring and baseline checks
- Run `harden.yml` to apply CIS Level 1 style hardening

## Prerequisites

Before starting, you need:

- An **x86_64 computer running Arch Linux** (a virtual machine works) with
  `sudo` access, internet access and a microSD card reader
- A **Raspberry Pi 4** with power supply and an Ethernet cable to your router
- A **microSD card** of 8 GB or more (its contents will be erased)
- Access to your **router's list of DHCP clients**, to find the Pi's address

You do everything on the Arch computer.

## Step 1: Install the Tools

The build script and Ansible run on the Arch computer.

```bash
sudo pacman -S --needed git ansible openssh zstd
```

You should see pacman finish with no errors.

## Step 2: Get the Project

Clone the repository and change into it.

```bash
git clone https://github.com/poshpaws/arch-pi.git
cd arch-pi
```

You should see `build-alarm-img.sh`, `ansible/` and `docs/`:

```bash
ls
```

```
ansible  build-alarm-img.sh  docs
```

## Step 3: Add Your SSH Key

The image only accepts SSH key logins, so it needs your public key.

Create a key if you don't have one (press Enter at each prompt):

```bash
[ -f ~/.ssh/id_ed25519.pub ] || ssh-keygen -t ed25519
```

Copy it next to the build script:

```bash
cp ~/.ssh/id_ed25519.pub authorized_keys
```

## Step 4: Build the Image

The script builds an 8 GB image called `pi1.img` and a compressed copy,
`pi1.img.zst`.

```bash
sudo ./build-alarm-img.sh 8G pi1.img
```

When asked, type a password and repeat it. Remember it: you will use it for
`sudo` on the Pi.

```
Password for archuser and root:
Repeat:
```

The build downloads Arch Linux ARM, updates every package inside the image
and installs the extras. This takes 15 to 40 minutes. It ends with:

```
Done: /home/you/arch-pi/pi1.img
Compressed: /home/you/arch-pi/pi1.img.zst
```

## Step 5: Write the Image to the SD Card

Insert the microSD card and list the disks:

```bash
lsblk -d -o NAME,SIZE,MODEL,TRAN
```

Find the card by its size (for example `sdb` with `29.7G`). In the next
command, replace `sdX` with that name.

> **Warning:** everything on that device is erased. Check the name twice.

```bash
zstd -dc pi1.img.zst | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

You should see `dd` report the bytes written, then return to the prompt.

## Step 6: Boot the Pi

1. Put the card in the Pi.
2. Connect the Ethernet cable.
3. Connect the power.

On first boot the Pi grows its filesystem to fill the card. Wait two minutes.

Open your router's list of DHCP clients and find the device named **alarm**.
Note its IP address and save it in a variable (use your address, not this
example):

```bash
PI_IP=192.0.2.21
```

## Step 7: Log In Once

Connect to the Pi with your key:

```bash
ssh archuser@$PI_IP
```

Type `yes` to accept the host key. You should get a prompt like:

```
[archuser@alarm ~]$
```

Log out:

```bash
exit
```

## Step 8: Create Your Inventory

Ansible reads your hosts from `ansible/inventories/local/`. Start from the
example:

```bash
cd ansible
cp -R inventories/example inventories/local
sed -i "s/192.0.2.21/$PI_IP/" inventories/local/hosts.ini
```

Check that Ansible can reach the Pi:

```bash
ansible pi1 -m ping
```

You should see:

```
pi1 | SUCCESS => {
    ...
    "ping": "pong"
}
```

## Step 9: Run the Site Playbook

`site.yml` names the Pi `pi1`, gives it its own package-signing key and
checks the image settings.

```bash
ansible-playbook site.yml -K
```

At `BECOME password:` type the password from Step 4.

The run ends with a recap and no failures:

```
PLAY RECAP *********************************************************
pi1    : ok=…   changed=…   unreachable=0   failed=0 ...
```

## Step 10: Harden the Pi

`harden.yml` applies the security settings: firewall, SSH limits, password
rules, kernel settings and more.

```bash
ansible-playbook harden.yml -K
```

The run ends with `failed=0`.

## Step 11: Check the Result

Run the site playbook again:

```bash
ansible-playbook site.yml -K
```

This time it changes nothing:

```
pi1    : ok=20   changed=0   unreachable=0   failed=0 ...
```

Try to log in with a password instead of your key:

```bash
ssh -o PubkeyAuthentication=no archuser@$PI_IP
```

The Pi refuses:

```
archuser@192.0.2.21: Permission denied (publickey).
```

Ask the Pi its name:

```bash
ssh archuser@$PI_IP hostname
```

```
pi1
```

## What You've Built

You've built an Arch Linux ARM image from scratch, booted a Raspberry Pi 4
from it, and brought it under Ansible management. Your Pi:

- logs in with your SSH key only
- has its own hostname, `pi1`
- has its own package-signing key
- has a firewall and CIS Level 1 style hardening applied
- can be configured again at any time with the same playbooks

## Next Steps

Now that you know the basics, try:

- [How to set up the vault password](../how-to/set-up-vault-password.md) so
  playbooks run without `-K`
- [How-to guides](../how-to/) for other tasks
- [Podman role](../../ansible/roles/podman/README.md) to run containers on
  the Pi
- [Minecraft role](../../ansible/roles/minecraft/README.md) for a game server
  with nightly NAS backups
- [Documentation index](../README.md) for reference and explanation pages
