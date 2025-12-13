# evdev hotplug for libvirt VMs (KVM switch friendly)

Attach/detach a physical **keyboard** and **mouse** to a running libvirt VM using evdev.
Designed for **hardware KVM switches** where input devices appear/disappear on the host.

This repo is intentionally minimal:

- `scripts/evdev-hotplug.sh` — udev entrypoint (Bash) that calls `virsh attach-device|detach-device --live`
- `readme.md` — copy/paste how-to (no deep theory)

## What you get

- VM can keep running with **no input devices** attached
- When the KVM is switched to the host → devices appear → **auto attach**
- When switched away → devices disappear → **auto detach**

## Prereqs (don’t skip)

- libvirt + QEMU working in **system mode**
- A VM already defined and running (you can start it before testing)
- A safe way back into the host if you lose local input (SSH/console recommended)
- Your devices show up under stable paths in `/dev/input/by-id/`

## 1) Pick your device paths

Switch the KVM **to the Linux host**, then:

```bash
ls -l /dev/input/by-id/
```

Pick:

- one keyboard: `...-event-kbd`
- one mouse: `...-event-mouse`

Tip: many gaming mice expose an extra `...-event-kbd` device. Don’t use it.

## 2) Create evdev XML files

```bash
sudo mkdir -p /etc/libvirt/devices
```

Create `/etc/libvirt/devices/evdev-kbd.xml` (replace the `dev=` path):

```xml
<input type='evdev'>
  <source dev='/dev/input/by-id/YOUR-KEYBOARD-event-kbd' grab='all' repeat='on'/>
</input>
```

Create `/etc/libvirt/devices/evdev-mouse.xml` (replace the `dev=` path):

```xml
<input type='evdev'>
  <source dev='/dev/input/by-id/YOUR-MOUSE-event-mouse' grab='all'/>
</input>
```

Note: the hotplug script attaches **every** XML matching `/etc/libvirt/devices/evdev-*.xml` by default.
So keep your filenames in the `evdev-*.xml` pattern.

## 3) Manual attach/detach baseline (must work first)

Set your VM name once:

```bash
VM_NAME="YOUR_VM_NAME"
```

Attach:

```bash
sudo virsh attach-device "$VM_NAME" /etc/libvirt/devices/evdev-kbd.xml --live
sudo virsh attach-device "$VM_NAME" /etc/libvirt/devices/evdev-mouse.xml --live
```

Detach:

```bash
sudo virsh detach-device "$VM_NAME" /etc/libvirt/devices/evdev-kbd.xml --live
sudo virsh detach-device "$VM_NAME" /etc/libvirt/devices/evdev-mouse.xml --live
```

If manual attach/detach doesn’t work, stop here and fix that before you add udev automation.

## 4) Install and configure the hotplug script

Download this repos script on the Linux host, then install the script to the default location:

```bash
wget https://raw.githubusercontent.com/macg4dave/kvm_evdev/refs/heads/main/scripts/evdev-hotplug.sh -O evdev-hotplug.sh
```

Make it executable:
```bash
chmod +x evdev-hotplug.sh
```

Install it to `/usr/local/bin/`:
```bash
sudo mv evdev-hotplug.sh /usr/local/bin/evdev-hotplug.sh
```

## 5) Add udev rules (auto attach/detach)

Create `/etc/udev/rules.d/99-kvm-evdev.rules` (replace device match strings). No XML paths are passed; the script loads every XML matching `/etc/libvirt/devices/evdev-*.xml` by default (or your `KVM_EVDEV_GLOB` override):

```udev
ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/YOUR-KEYBOARD-event-kbd*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh add YOUR_VM_NAME"

ACTION=="remove", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/YOUR-KEYBOARD-event-kbd*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh remove YOUR_VM_NAME"

ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/YOUR-MOUSE-event-mouse*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh add YOUR_VM_NAME"

ACTION=="remove", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/YOUR-MOUSE-event-mouse*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh remove YOUR_VM_NAME"
```

Reload rules:

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=input
```

## 6) Permissions

QEMU/libvirt must be able to read the input devices.

On many systems this means adding the QEMU user to the `input` group (names vary by distro):

```bash
sudo usermod -aG input qemu
```

Reboot recommended.

## Expected behavior

- Switch KVM **to host** → devices appear → udev runs → input attaches to VM
- Switch KVM **away** → devices disappear → udev runs → input detaches from VM
- VM keeps running the whole time

## If something doesn’t work (quick checks)

- Confirm manual attach/detach works (step 3)
- Confirm the udev rule matches your device (`/dev/input/by-id/` name)
- Confirm the script is installed at `/usr/local/bin/evdev-hotplug.sh` and is executable
- Confirm your udev `RUN+=` line passes the correct VM name as the 2nd argument
- Confirm there are XML files matching `/etc/libvirt/devices/evdev-*.xml` (or your `KVM_EVDEV_GLOB` override)

## Additional notes

This README passes the VM name explicitly (as the 2nd argument) in the examples below, so you don’t need to edit `VM_CANDIDATES`.

By default, the script loads all XML files matching:

- `/etc/libvirt/devices/evdev-*.xml`

If your XMLs live elsewhere, override it with:

- `KVM_EVDEV_GLOB=/some/other/path/evdev-*.xml`

Script usage (manual test):

```bash
# Explicit VM via arg
sudo /usr/local/bin/evdev-hotplug.sh add YOUR_VM_NAME
sudo /usr/local/bin/evdev-hotplug.sh remove YOUR_VM_NAME
```