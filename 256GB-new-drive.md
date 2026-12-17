# Format and Auto-Mount a 256 GB Drive on Ubuntu Server 26.04

> **Warning:** Steps 2 and 3 erase data on `/dev/sdb`. Confirm it is the intended 256 GB disk. dev/sdb1` formatted as ext4; **do not repeat formatting on that disk** unless you want to erase it. Reformatting creates a new UUID.

## 1. Identify the drive

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
```

Example: `/dev/sda` = Ubuntu system disk; `/dev/sdb` = 256 GB data disk.

NAME                       SIZE TYPE FSTYPE      MOUNTPOINTS    
loop0                      1.5M loop squashfs    /snap/hwctl/123    
loop1                      1.5M loop squashfs    /snap/hwctl/146    
loop2                     66.8M loop squashfs    /snap/core24/1643    
loop3                     50.1M loop squashfs    /snap/snapd/27710    
sda                        120G disk    
├─sda1                       1M part    
├─sda2                       2G part ext4        /boot    
└─sda3                     118G part LVM2_member    
  └─ubuntu--vg-ubuntu--lv   59G lvm  ext4        /    
sdb                        256G disk    
sr0                        2.7G rom  iso9660    

## 2. Create one full-size partition (new, blank disk only)

```bash
sudo fdisk /dev/sdb
```

Inside `fdisk`, enter these **one at a time**:

```text
g
n
```

Press **Enter three times** to accept the default partition number, first sector, and last sector. Then enter:

```text
w
```

Welcome to fdisk (util-linux 2.41.3).      
Changes will remain in memory only, until you decide to write them.    
Be careful before using the write command.    

Device does not contain a recognized partition table.    
Created a new DOS (MBR) disklabel with disk identifier 0x409c71a0.    

Command (m for help): g    
Created a new GPT disklabel     (GUID: 4873F402-9312-41C0-A448-1086ED832E5C).

Command (m for help): n    
Partition number (1-128, default 1):    
First sector (2048-536870878, default 2048):    
Last sector, +/-sectors or +/-size{K,M,G,T,P} (2048-536870878, default 536868863):    

Created a new partition 1 of type 'Linux filesystem' and of size 256 GiB.    

Command (m for help): w    
The partition table has been altered.    
Calling ioctl() to re-read partition table.    
Syncing disks.    

Verify:

```bash
lsblk /dev/sdb
```

NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS    
sdb      8:16   0  256G  0 disk    
└─sdb1   8:17   0  256G  0 part    

## 3. Format as ext4 (new partition only)

```bash
sudo mkfs.ext4 -L STORAGE /dev/sdb1
```

mke2fs 1.47.2 (1-Jan-2025)    
Creating filesystem with 67108352 4k blocks and 16777216 inodes    
Filesystem UUID: 0e0ed4d1-e038-4bc9-9d2f-046df05e4b4f    
Superblock backups stored on blocks:    
        32768, 98304, 163840, 229376, 294912, 819200, 884736, 1605632, 2654208,    
        4096000, 7962624, 11239424, 20480000, 23887872    

Allocating group tables: done    
Writing inode tables: done    
Creating journal (262144 blocks): done    
Writing superblocks and filesystem accounting information: done    

## 4. Check filesystem and UUID

```bash
lsblk -f
sudo blkid /dev/sdb1
```

Output:

sdb    
└─sdb1    
     ext4   1.0   STORAGE                         0e0ed4d1-e038-4bc9-9d2f-046df05e4b4f    

## 5. Create mount point and test

```bash
sudo mkdir -p /mnt/storage
sudo mount -U 0e0ed4d1-e038-4bc9-9d2f-046df05e4b4f /mnt/storage
findmnt /mnt/storage
```

TARGET       SOURCE    FSTYPE OPTIONS    
/mnt/storage /dev/sdb1 ext4   rw,relatime    

## 6. Auto-mount at boot

Backup `/etc/fstab` first:

```bash
sudo cp /etc/fstab /etc/fstab.backup
sudo nano /etc/fstab
```

Add this **one line** at the bottom:

```fstab
UUID=0e0ed4d1-e038-4bc9-9d2f-046df05e4b4f /mnt/storage ext4 defaults,nofail 0 2
```

Save and test:

```bash
sudo systemctl daemon-reload
sudo findmnt --verify --verbose
sudo mount -a
findmnt /mnt/storage
```
/    
   [ ] target exists    
   [ ] source /dev/disk/by-id/dm-uuid-LVM-lVYo7uDBoQfGhrdVYPKa1WIG36gqq0J1RaLQdqQYlIKZjKTxhFAecdGiqzz1tS4k exists    
   [ ] FS type is ext4    
/boot    
   [ ] target exists    
   [ ] source /dev/disk/by-uuid/afb2cce4-596b-4e1e-b5ff-3734d4721656 exists    
   [ ] FS type is ext4    
none    
   [W] non-bind mount source /swap.img is a directory or regular file    
   [ ] FS type is swap    
/mnt/storage    
   [ ] target exists    
   [ ] userspace options: nofail    
   [ ] UUID=0e0ed4d1-e038-4bc9-9d2f-046df05e4b4f translated to /dev/sdb1    
   [ ] source /dev/sdb1 exists    
   [ ] FS type is ext4    

0 parse errors, 0 errors, 1 warning    
TARGET       SOURCE    FSTYPE OPTIONS    
/mnt/storage /dev/sdb1 ext4   rw,relatime    

## The warning

[W] non-bind mount source /swap.img is a directory or regular file    
This happens because Ubuntu uses a swap file rather than a dedicated swap partition. It's a common findmnt warning and doesn't require fixing    


**Note:** This UUID is from the original formatting. If you run `mkfs.ext4` again, replace the UUID in Steps 5 and 6 with the new one from `blkid`.

## Allow user ubuntu26 to write to disk without sudo

```bash
sudo chown ubuntu26:ubuntu26 /mnt/storage
```

## test

```bash
touch /mnt/storage/test1.txt
ls -l /mnt/storage/test1.txt
```
