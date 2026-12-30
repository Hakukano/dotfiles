# Table of Contents

- [Arch](#arch)
  - [Example](#example)
  - [Post-installation](#post-installation)
- [Installation](#installation)
  - [Before running install.sh](#before-running-installsh)
  - [After running install.sh](#after-running-installsh)

# Arch

Follow the Installation guide on https://wiki.archlinux.org/index.php/Installation_guide

## Example

### Check EFI or not

```
ls /sys/firmware/efi/efivars
```

### Update cystem clock

```
timedatectl set-ntp true
```

### Partition disk

```
fdisk /dev/sda
```

- EFI + GPT

```
g
n
1
<enter>
+512M
t
uefi
n
2
<enter>
+1G
t
2
swap
n
3
<enter>
<enter>
t
3
linux
w
mkfs.fat -F32 /dev/sda1
mkfs.ext4 /dev/sda3
mkswap /dev/sda2
mount /dev/sda3 /mnt
mkdir /mnt/boot
mount /dev/sda1 /mnt/boot
swapon /dev/sda2
```

- BIOS + MBR

```
o
n
p
1
<enter>
+1G
t
swap
n
p
2
<enter>
<enter>
t
2
linux
w
mkfs.ext4 /dev/sda2
mkswap /dev/sda1
mount /dev/sda2 /mnt
swapon /dev/sda1
```

### Pacstrap

```sh
pacstrap /mnt base linux linux-firmware vim net-tools networkmanager sudo grub
```

### Config system

```
genfstab -U /mnt >> /mnt/etc/fstab
arch-chroot /mnt
ln -sf /usr/share/zoneinfo/America/Toronto /etc/localtime
hwclock --systohc
# Edit /etc/locale.gen and uncomment en_US.UTF-8 UTF-8 and other needed locales
locale-gen
echo 'LANG=en_US.UTF-8' > /etc/locale.conf
echo ${myhostname} > /etc/hostname
echo -e "127.0.0.1	localhost\n::1		localhost\n127.0.1.1	${myhostname}.localdomain	${myhostname}" > /etc/hosts
passwd
```

### Bootloader

- EFI + GPT

```
pacman -S efibootmgr
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
```

- BIOS + MBR

```
grub-install --target=i386-pc /dev/sda
```

### Microcode

```
pacman -S intel-ucode
grub-mkconfig -o /boot/grub/grub.cfg
```

Check if the microcode is generated

```
grep 'intel-ucode' /boot/grub/grub.cfg
```

### Finishing

```
exit
umount -R /mnt
reboot
```

## Post-installation

### After guide su

```sh
systemctl start NetworkManager
systemctl enable NetworkManager
groupadd sudo
useradd -m XXX
passwd XXX
usermod -aG sudo XXX
visudo
uncomment %sudo
exit
```

### In user space

```sh
sudo pacman -Syu
sudo pacman -S --needed base-devel git
mkdir ~/Git
cd ~/Git
git clone https://aur.archlinux.org/paru.git
cd paru
makepkg -si
sudo pacman -S openssh
ssh-keygen
sudo ssh-keygen -A
sudo systemctl start sshd
sudo systemctl enable sshd
```

# Installation

1. Create ~/Git, clone this repo into it.

2. Run install.sh, follow the prompt to setup

## Before running install.sh

- Install `paru` on Arch, see [Post-installation](#post-installation). The `asdf` and `niri` models need it.
- Run `mkdir -p ~/.config/environment.d`.
- Move away any config that already exists, such as `~/.config/niri` or `~/.config/dms`. The wizard does not overwrite existing files.

## After running install.sh

The wizard installs one model at a time. For the desktop, install `niri`, and also `nvidia` on laptops with Intel and NVIDIA graphics. Install `ufw` for a firewall and `fcitx5` for Japanese input.

### Shell

Make zsh the default shell:

```sh
chsh -s "$(command -v zsh)"
```

Create `~/.config/zsh/local.zsh`. It is ignored by git, so it has to be written on every machine:

```zsh
export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"

if [[ -o login && $TTY == /dev/tty1 && -z $WAYLAND_DISPLAY && -z $DISPLAY ]] && (( $+commands[niri-session] )); then
    exec niri-session
fi
```

The first line makes tools installed by asdf available. Open a new shell after adding it, then run the wizard again for models that depend on asdf. The rest starts niri when logging in on tty1.

### Tmux

Start tmux and press the prefix followed by `I` to install the plugins.

### Reboot

Reboot after installing `niri` or `nvidia`. The sound firmware and the GPU driver are only loaded at boot.

If the screen stays black after installing `nvidia`, log in on another tty with `Ctrl+Alt+F3` and remove the driver:

```sh
sudo pacman -Rns nvidia-open nvidia-utils nvidia-prime
```

### GTK colors and cursor

Inside niri, open the app theming settings and click "Apply GTK colors":

```sh
dms ipc call settings openWith theme_apps
```

Set the cursor for GTK apps:

```sh
gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Classic
```

### Firewall

`ufw` blocks incoming connections except SSH. Allow other ports by hand, for example for Wormhole:

```sh
sudo ufw allow 47800
```

### Keyring

Log out and back in after installing `niri`, so the keyring is unlocked with the login password.

### Japanese input

Log out and back in after installing `fcitx5`. Switch between English and Japanese with `Super+Space`.

### Wallpaper

Images in `configs/dms/wallpapers` are ignored by git. Copy one there and select it:

```sh
dms ipc call wallpaper set ~/.config/dms/wallpapers/<image>
```

### Display

The `output` block in `configs/niri/config.kdl` only matches one laptop panel. For another display, find its name and modes and add a block for it:

```sh
niri msg outputs
```

### Checks

```sh
wpctl status
nvidia-smi
journalctl --user -b -t niri | grep "render node"
```

`wpctl status` should list the speakers under "Sinks". On hybrid laptops, niri should render on the Intel GPU. Use `prime-run <command>` to run an app on the NVIDIA GPU.
