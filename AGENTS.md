# AI agent instructions

Applies to Codex, Claude Code, Copilot and other coding agents. Read the relevant existing documentation before implementation. Preserve any project-specific rules.

## Engineering scope and verification

- Inspect current work, relevant code/tests and existing open issues/PRs before editing; preserve unrelated changes. Disclose unavailable checks.
- Reuse existing helpers and keep one authoritative implementation of each behaviour. Do not add speculative layers, dependencies or unrelated rewrites. Prefer one logical change per PR; around 400 changed lines is a review signal, not a hard limit. Explain larger reviewable stages first.
- Add a regression test that fails before the bug fix where feasible, and verification for new behaviour. Do not weaken assertions, hide failures, skip required tests or invent results. Review the entire diff.
- Use the highest applicable verification tier. Existing project checks remain mandatory; the tiers add evidence, not exceptions.
- Report source identity, environment, exact commands and observed exit status, actual passed/failed/ignored/skipped counts where available, missing coverage, measured regressions or not measured, and a readiness verdict. Disclose AI tool/model and role. Static checks do not prove runtime behaviour; required missing evidence means not yet verified.
- Record durable discoveries and architectural decisions in existing project docs (or a small engineering handoff when needed), with date, source identity, evidence, rationale, unresolved uncertainty and next check. Keep current behaviour distinct from plans and update user docs alongside user-visible changes.
- Never commit secrets, private runtime data or generated build output. Commit, push, publish and perform live or privileged operations only within the user's authorisation. Use isolated fixtures and temporary test environments.

Read readme.md and scripts/evdev-hotplug.sh. Preserve minimal udev/libvirt architecture and stable device-path selection. Never detach or attach real keyboard/mouse or change a VM without explicit authorisation and an independent recovery console.

- Tier 0: documentation review.
- Tier 1: bash -n, ShellCheck where available, regression cases for event and path parsing.
- Tier 2: mocked virsh/udev add/remove sequences including repeats, missing devices, stopped VM, failure and cancellation; verify exactly intended device actions.
- Tier 3: authorised disposable VM with spare input and independent access; verify actual attach/detach and recovery before claiming live functionality.
