#!/bin/bash
set -e

VM="fedora_gpu"
ACTION="$1"
DEVICE="$2"

case "$ACTION" in
  add)
    /usr/bin/virsh attach-device "$VM" "$DEVICE" --live
    ;;
  remove)
    /usr/bin/virsh detach-device "$VM" "$DEVICE" --live
    ;;
esac
