#!/bin/bash
set -euo pipefail

# Simple helper to attach/detach a set of evdev XMLs to a KVM guest.
# How to use:
# - Set VM names below in priority order; the first running one is auto-picked when no VM is provided.
# - Or set the VM explicitly: `KVM_EVDEV_VM=win ./evdev-hotplug.sh add`
# - Or pass the VM as the second arg: `./evdev-hotplug.sh remove fedora`
# - XMLs are loaded from ${DEVICE_GLOB}; override with KVM_EVDEV_GLOB if needed.
# Configure the VMs you expect to hotplug into.
# - Set the list in priority order; the first running VM in this list is chosen when none is specified.
# - Examples: ("win") or ("win" "fedora" "truenas")
VM_CANDIDATES=("win")

ACTION="${1:-}"
# VM can be provided via env, CLI arg, or auto-picked from VM_CANDIDATES.
VM="${KVM_EVDEV_VM:-${2:-}}"
# Override the glob if your XMLs live elsewhere.
DEVICE_GLOB="${KVM_EVDEV_GLOB:-/etc/libvirt/devices/evdev-*.xml}"

usage() {
  echo "Usage: $0 {add|remove} [vm-name]" >&2
  echo "  (optional) set VM via env: KVM_EVDEV_VM=<vm-name>" >&2
  echo "Attaches/detaches all device XMLs matching ${DEVICE_GLOB} to the target VM." >&2
  echo "If no VM is given, the script picks the first running VM found in VM_CANDIDATES (priority order)." >&2
}

if [[ -z "$ACTION" ]]; then
  usage
  exit 2
fi

case "$ACTION" in
  add|remove)
    ;;
  *)
    usage
    exit 2
    ;;
esac

# Build a quick lookup of running VMs to avoid multiple virsh calls.
mapfile -t running_vms < <(/usr/bin/virsh list --state-running --name | sed '/^$/d')

if [[ -z "$VM" ]]; then
  # If there's only one running VM, use it (works even when VM names change).
  if ((${#running_vms[@]} == 1)); then
    VM="${running_vms[0]}"
    echo "Detected only running VM: ${VM}" >&2
  fi

fi

if [[ -z "$VM" ]]; then
  # Pick the first running VM from the configured list (priority order).
  VM=""
  for candidate in "${VM_CANDIDATES[@]}"; do
    for running in "${running_vms[@]}"; do
      if [[ "$candidate" == "$running" ]]; then
        VM="$running"
        break 2
      fi
    done
  done

  if [[ -n "$VM" ]]; then
    echo "Detected running VM from VM_CANDIDATES (priority order): ${VM}" >&2
  else
    if ((${#running_vms[@]} == 0)); then
      echo "No running VMs found. Start a VM, or set KVM_EVDEV_VM / pass a VM name." >&2
    else
      echo "Multiple running VMs and none matched VM_CANDIDATES (${VM_CANDIDATES[*]})." >&2
      echo "Running VMs: ${running_vms[*]}" >&2
      echo "Set KVM_EVDEV_VM, pass a VM name, or update VM_CANDIDATES." >&2
    fi
    exit 2
  fi
fi

mapfile -t devices < <(compgen -G "$DEVICE_GLOB" || true)

if ((${#devices[@]} == 0)); then
  echo "No device XMLs found matching ${DEVICE_GLOB}" >&2
  exit 2
fi

for device in "${devices[@]}"; do
  if [[ "$ACTION" == "add" ]]; then
    /usr/bin/virsh attach-device "$VM" "$device" --live
  else
    /usr/bin/virsh detach-device "$VM" "$device" --live
  fi
done
