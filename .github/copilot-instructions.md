# Copilot instructions for this repo

## What this repo is (keep it simple)
- A **working-only** setup for hotplugging evdev keyboard/mouse into a libvirt VM when a **hardware KVM switch** makes devices appear/disappear.
- Code is intentionally minimal: one Bash script + a how-to README.

Key files:
- `scripts/evdev-hotplug.sh` — udev entrypoint: `add|remove [vm-name]` → attaches/detaches **all** evdev XMLs matching a glob using `virsh ... --live`.
- `readme.md` — end-user **how-to** (commands + examples). Avoid deep theory here.

## How it works (one-screen mental model)
1. KVM switch toggles → input devices appear/disappear as `/dev/input/event*` (stable symlinks under `/dev/input/by-id/`).
2. udev rules (examples in `readme.md`) match `ENV{DEVLINKS}` and call the script.
3. Script attaches/detaches the evdev XML to a running VM using `virsh ... --live`.

## Bash-only expectations
- Keep changes **Bash and coreutils only**. No Python/daemons/systemd services added unless the repo explicitly grows to need it.
- The script must remain compatible with **udev RUN+=**: non-interactive, fast, minimal output.
- Preserve the public interface udev depends on:
  - `evdev-hotplug.sh add [vm-name]`
  - `evdev-hotplug.sh remove [vm-name]`
  - VM can also be set via `KVM_EVDEV_VM=...`
  - XMLs are loaded from `/etc/libvirt/devices/evdev-*.xml` by default (override via `KVM_EVDEV_GLOB`).

## ShellCheck rules (required)
- Any changes to `scripts/*.sh` must be **ShellCheck-clean**.
- Prefer quoting, simple conditionals, and explicit `case` handling; avoid clever Bash.
- If you add new variables/flags, keep them obvious and document them in `readme.md`.

## Docs style (end-user how-to, not deep tech)
- `readme.md` should stay as a copy/paste friendly recipe: short sections, concrete commands, and one “known-working” way.
- Avoid  alternatives, or hypervisor deep dives.
- keep the tone friendly and approachable; assume the user is competent but new to evdev hotplugging.

## What to sanity-check after edits
- Manual baseline from `readme.md` still matches reality:
  - `virsh attach-device <VM> /etc/libvirt/devices/evdev-kbd.xml`
  - `virsh detach-device <VM> /etc/libvirt/devices/evdev-kbd.xml`
- udev invocation still calls the script with `add|remove [vm-name]` (and `KVM_EVDEV_VM=...` still works if you use it).
