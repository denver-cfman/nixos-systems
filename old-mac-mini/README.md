# old-mac-mini
---

          ▗▄▄▄       ▗▄▄▄▄    ▄▄▄▖             giezac@old-mac-mini
          ▜███▙       ▜███▙  ▟███▛             -------------------
           ▜███▙       ▜███▙▟███▛              OS: NixOS 26.11 (Zokor) x86_64
            ▜███▙       ▜██████▛               Host: Macmini2,1 (1.0)
     ▟█████████████████▙ ▜████▛     ▟▙         Kernel: Linux 6.18.55
    ▟███████████████████▙ ▜███▙    ▟██▙        Uptime: 11 mins
           ▄▄▄▄▖           ▜███▙  ▟███▛        Packages: 593 (nix-system)
          ▟███▛             ▜██▛ ▟███▛         Shell: bash 5.3.15
         ▟███▛               ▜▛ ▟███▛          Display (VGA TO HDMI): 1920x1080 in 23", 60 Hz
         
▟███████████▛                  ▟██████████▙    Terminal: /dev/pts/0 10.5p1
▜██████████▛                  ▟███████████▛    CPU: Intel(R) Core(TM)2 T7200 (2) @ 2.00 GHz
      ▟███▛ ▟▙               ▟███▛             GPU: Intel Mobile 945GM/GMS, 943/940GML Express Integrated Graphics Controller [Integrated]
     ▟███▛ ▟██▙             ▟███▛              Memory: 292.83 MiB / 2.87 GiB (10%)
    ▟███▛  ▜███▙           ▝▀▀▀▀               Swap: 0 B / 4.00 GiB (0%)
    ▜██▛    ▜███▙ ▜██████████████████▛         Disk (/): 8.44 GiB / 109.47 GiB (8%) - ext4
     ▜▛     ▟████▙ ▜████████████████▛          Local IP (enp1s0): 10.0.85.154/24
           ▟██████▙         ▜███▙              Locale: en_US.UTF-8
          ▟███▛▜███▙         ▜███▙             
         ▟███▛  ▜███▙         ▜███▙                                    
         ▝▀▀▀    ▀▀▀▀▘         ▀▀▀▘                                    
     
---
### check this flake
```
nix flake check -v -L --no-build --no-write-lock-file --all-systems github:denver-cfman/nixos-systems?ref=main
```

### show this flake
```
nix flake show --all-systems --json github:denver-cfman/nixos-systems?ref=main | jq '.'
```

### remote install via nixos-anywhere
#### On booted host (as nixos)
```bash
passwd
```
Then from any system with nix already installed
```bash
nix run github:nix-community/nixos-anywhere --extra-experimental-features "flakes nix-command" -- --flake 'github:denver-cfman/nixos-systems?ref=main#old-mac-mini' --target-host nixos@10.0.85.186
```
---

# 1. Inspect disk layout, filesystem label, and MBR partition table
lsblk -o NAME,FSTYPE,SIZE,MOUNTPOINT,LABEL /dev/sda
sudo fdisk -l /dev/sda

# 2. Activate MBR bootable flag on /dev/sda1 (for BIOS/CSM MBR targets)
sudo sfdisk --activate /dev/sda 1
sudo fdisk -l /dev/sda | grep -E "Device|/dev/sda1"

# 3. Mount root partition and inspect /mnt/boot and /mnt/boot/grub
sudo mount /dev/disk/by-label/nixos /mnt
sudo ls -la /mnt/boot /mnt/boot/grub

# 4. Bind-mount virtual filesystems for chroot/target operations
for d in /dev /dev/pts /proc /sys; do sudo mount --bind "$d" "/mnt$d"; done

# 5. Locate grub-install and install i386-pc GRUB onto /dev/sda
which grub-install 2>/dev/null || find /mnt/nix/store -maxdepth 3 -name grub-install -type f 2>/dev/null | head -n 5
sudo /run/current-system/sw/bin/grub-install --target=i386-pc --boot-directory=/mnt/boot --recheck /dev/sda

# 6. Verify MBR boot code and 0x55aa signature on sector 0
sudo dd if=/dev/sda bs=512 count=1 2>/dev/null | od -tx1 -An

# 7. Unmount bind mounts and /mnt cleanly, then reboot into /dev/sda
for d in /mnt/dev/pts /mnt/dev /mnt/proc /mnt/sys /mnt; do sudo umount "$d" 2>/dev/null || true; done
sudo reboot

# 8. Post-boot health checks and declarative NixOS rebuild
hostnamectl
systemctl --failed
ip -br addr
systemctl is-active sshd
sudo nixos-rebuild switch --flake 'github:denver-cfman/nixos-systems?ref=main#old-mac-mini'

---

### remote update nix (nixos-rebuild) on cluster head
#### nixos-rebuild
```
sudo nixos-rebuild dry-activate --impure --refresh --flake github:denver-cfman/nixos-systems?ref=main#old-mac-mini --no-write-lock-file
```

#### deploy-rs
```
K3S_TOKEN=thisisjustatest nix run github:serokell/deploy-rs github:denver-cfman/nixos-systems?ref=main#old-mac-mini -- -s -d --ssh-user giezac --hostname 10.0.81.99
```
#### build iso image for install
```
sudo nix build --impure --refresh --rebuild --no-update-lock-file -L -v github:denver-cfman/nixos-systems?ref=tinker#nixosConfigurations.old-mac-mini.config.system.build.isoImage --extra-experimental-features "flakes nix-command"
```

#### Test Compile of a single package
```
nix build github:NixOS/nixpkgs/e4f449ab51a283676d3b520c3dbaa3eafa5025b4#pkgsCross.aarch64-multiplatform.screen
```
