Below is a **clean, working-only README.md** that documents exactly what *does* work in your setup.
No theory, no alternatives, no USB-controller talk. This is evdev + KVM + udev, end-to-end.

You can drop this straight into a Git repo and extend it later.

---

# libvirt-evdev-kvm-autobind

Reliable **keyboard and mouse passthrough to a libvirt VM using evdev**, designed for **KVM switch setups** where devices appear and disappear dynamically.

This project documents a **known-working configuration** on:

* Rocky Linux 9
* libvirt / QEMU (system mode)
* GPU passthrough VMs
* Physical keyboard + mouse connected via a **hardware KVM switch**

No USB controller passthrough. No SPICE/VNC input dependency.

---

## What this solves

* VM boots even if keyboard/mouse are not present
* Keyboard/mouse attach automatically when the KVM is switched to the host
* Keyboard/mouse detach cleanly when switched away

---

## How it works (high level)

1. **evdev input** is used to inject keyboard/mouse events directly into QEMU
2. Devices are referenced via **stable `/dev/input/by-id/` paths**
3. **udev rules** watch for device add/remove events
4. udev calls `virsh attach-device` / `detach-device` dynamically
5. The VM never stores evdev devices permanently in its XML

---

## Prerequisites

* libvirt running in **system mode**
* VM already defined and working
* SSH or out-of-band access to the host (recommended)
* KVM switch that exposes HID devices normally to Linux

---

## 1. Identify the correct input devices

Switch the KVM **to the Linux host**, then run:

```bash
ls -l /dev/input/by-id/
```

Example output (real-world):

```text
usb-SINO_WEALTH_GXT_1863_Keyboard-event-kbd
usb-Corsair_CORSAIR_IRONCLAW_RGB_Gaming_Mouse_...-event-mouse
usb-Corsair_CORSAIR_IRONCLAW_RGB_Gaming_Mouse_...-event-kbd   (DO NOT USE)
```

### Important

* Use **one real keyboard**
* Use **one real mouse**
* Ignore any `*-event-kbd` entries exposed by gaming mice (macros, vendor junk)

---

## 2. Create evdev device XML files

Create a directory to store evdev device definitions:

```bash
mkdir -p /etc/libvirt/devices
```

### Keyboard (`evdev-kbd.xml`)

```xml
<input type='evdev'>
  <source dev='/dev/input/by-id/usb-SINO_WEALTH_GXT_1863_Keyboard-event-kbd' grab='all' repeat='on'/>
</input>
```

### Mouse (`evdev-mouse.xml`)

```xml
<input type='evdev'>
  <source dev='/dev/input/by-id/usb-Corsair_CORSAIR_IRONCLAW_RGB_Gaming_Mouse_0500B026AE05DC49670ADB54F5001BC0-event-mouse' grab='all'/>
</input>
```

Notes:

* `grab='all'` ensures the host releases the device

---

## 3. Test manual attach / detach (baseline)

Before automating anything, confirm manual control works.

```bash
virsh attach-device You_VM_Name_Here /etc/libvirt/devices/evdev-kbd.xml
virsh attach-device You_VM_Name_Here /etc/libvirt/devices/evdev-mouse.xml
```

Detach:

```bash
virsh detach-device You_VM_Name_Here /etc/libvirt/devices/evdev-kbd.xml
virsh detach-device You_VM_Name_Here /etc/libvirt/devices/evdev-mouse.xml
```

If this works, **stop here and do not proceed** until it does.

---

## 4. Create hotplug script

Download or create the hotplug script:

wget https://raw.githubusercontent.com/yourusername/libvirt-evdev-kvm-autobind/main/evdev-hotplug.sh -O /usr/local/bin/evdev-hotplug.sh
chmod +x /usr/local/bin/evdev-hotplug.sh

```bash
vim /usr/local/bin/evdev-hotplug.sh
#!/bin/bash
VM_NAME="Your_VM_Name_Here"
ACTION=$1
DEVICE_XML=$2
if [ "$ACTION" == "add" ]; then
    virsh attach-device "$VM_NAME" "$DEVICE_XML"
elif [ "$ACTION" == "remove" ]; then
    virsh detach-device "$VM_NAME" "$DEVICE_XML"
else
    echo "Usage: $0 {add|remove} /path/to/device.xml"
    exit 1
fi
```

## 5. udev automation (auto attach / detach)

Create the udev rules file:

```bash
vim /etc/udev/rules.d/99-kvm-evdev.rules
```

### Example rules (working)

```udev
ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/usb-SINO_WEALTH_GXT_1863_Keyboard-event-kbd*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh add /etc/libvirt/devices/evdev-kbd.xml"

ACTION=="remove", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/usb-SINO_WEALTH_GXT_1863_Keyboard-event-kbd*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh remove /etc/libvirt/devices/evdev-kbd.xml"

ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/usb-Corsair_CORSAIR_IRONCLAW_RGB_Gaming_Mouse*-event-mouse*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh add /etc/libvirt/devices/evdev-mouse.xml"

ACTION=="remove", SUBSYSTEM=="input", KERNEL=="event*", \
  ENV{DEVLINKS}=="*/usb-Corsair_CORSAIR_IRONCLAW_RGB_Gaming_Mouse*-event-mouse*", \
  RUN+="/usr/local/bin/evdev-hotplug.sh remove /etc/libvirt/devices/evdev-mouse.xml"
```

Reload rules:

```bash
udevadm control --reload-rules
udevadm trigger --subsystem-match=input
```

---

## 6. Required permissions

Ensure libvirt/QEMU can read input devices:

```bash
usermod -aG input qemu
usermod -aG input libvirt
```

Reboot recommended.

---

## Expected behaviour (this is correct)

* Switching KVM **to host** → devices appear → auto attach to VM
* Switching KVM **away** → devices disappear → auto detach
* VM continues running with no input
* Switching back restores input without restarting the VM

This is the **only stable way** evdev works with a KVM switch.

---


## Future extensions (out of scope here)

* Serial-based control plane
* Input multiplexing
* VM-side input arbitration
* State tracking daemon instead of raw udev

---

## License

MIT

---

