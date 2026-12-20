---
name: scan-server-secrets
description: Scan the home server for secrets stored on the partition its TPM unlocks by itself instead of on /data, explain what was found and help move it. Use when asked to scan for sensitive files, check what a thief could reach, or audit where logins, keys, browser data or tokens are stored on the server.
---

# Scan the home server for exposed secrets

This machine has two kinds of storage:

- The **system partition** (`/`, including `/home`) is opened by the TPM on every boot, wherever the machine is. Only the login password protects what is on it.
- **`/data`** is opened only by the Tang server, which answers only the home IP address. Secrets belong here. A fixed list of home folders (`/etc/server-private.list`: `~/.ssh`, `~/.claude`, browser profiles, `~/Documents`, `~/.private`, ...) is mounted from `/data`.

`server-scan` reads the system partition itself, including files hidden underneath those mounted folders, plus the unencrypted EFI partition. It changes nothing.

## Steps

1. Run `sudo -n server-scan --json`. It is allowed without a password. If `/data` is locked the result says so; tell the user and stop, because the private folders cannot be checked then.
2. Read the JSON:
   - `problems`: things that are wrong with the setup itself (a private folder not mounted, container storage on the wrong partition). Report these first.
   - `findings`: each has `path`, `category`, `priority` (1 = move it, 2 = look at it, 3 = low), `hidden_under` and `move_with`.
   - `expected`: things that have to stay on the system partition, with the reason. Mention them in one line; they need no action.
3. Report to the user, most serious first, grouped by category. Say what each finding is and why it matters. **Never print the contents of a finding**, and do not open key, token or credential files to look inside: the path and category are enough.
4. Propose the fix for each group, and let the user run the commands that need `sudo` themselves (suggest the `! ` prefix):
   - A folder in the home directory (`move_with` is set): `sudo server-storage private-add <move_with>`. It moves the folder's contents to `/data` and mounts it back in place.
   - A single file at the top of the home folder: move it into `~/.private/`. If a program insists on that path, look for a setting or environment variable that relocates it, and say so if there is none.
   - `hidden_under` is set: the file sits underneath a folder that is mounted from `/data`, so it is invisible in normal use but still on the system partition. `sudo server-scan --clean-hidden` deletes those.
   - A false positive the user has checked: add its path (globs allowed) to `/etc/server-scan.allow`.
   - Anything under `/root` or `/etc`: explain what wrote it and ask before suggesting a move.
5. After the user has applied the fixes, run the scan again and confirm what is left.

## Notes

- Do not "fix" findings by deleting them unless the user asks: moving is the default.
- Priority 3 findings (shell histories, personal documents) are listed by folder only. Use `sudo -n server-scan --all` when the user wants every file.
- `sudo server-setup status` checks the rest of the machine (Secure Boot, TPM, Tang, Tailscale).
