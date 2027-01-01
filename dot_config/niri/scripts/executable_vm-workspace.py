#!/usr/bin/env python3
"""Keeps the workspace "VMs" for virtual machines. niri's config starts it.

- It stays the first workspace of its monitor.
- A VM window always goes there. niri's window rule does that when it opens; this catches the
  ones that get their title late, or were open already.
- Any other window that opens there goes to the workspace next to it, the second one.
  Put a window there yourself and it stays. So do floating ones: a password prompt should not
  take you out of the VM you are in.
"""
import json
import os
import socket

NAME = "VMs"
PATH = os.environ["NIRI_SOCKET"]


def request(message):
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(PATH)
        s.sendall((json.dumps(message) + "\n").encode())
        return json.loads(s.makefile().readline())


def action(name, **fields):
    request({"Action": {name: fields}})


def is_vm(window):
    return window["app_id"] == "virt-manager" and " on QEMU/KVM" in (window["title"] or "")


class Keeper:
    def __init__(self):
        self.workspaces = {}
        self.seen = set()
        self.home = None  # id of the workspace, also after you gave it another name

    def on_workspaces(self, workspaces):
        self.workspaces = {w["id"]: w for w in workspaces}
        named = [w["id"] for w in workspaces if w["name"] == NAME]
        if named:
            self.home = named[0]
        if self.home not in self.workspaces:
            self.home = None
            return
        if self.workspaces[self.home]["idx"] != 1:
            action("MoveWorkspaceToIndex", index=1, reference={"Id": self.home})

    def elsewhere(self):
        output = self.workspaces[self.home]["output"]
        return next((w["id"] for w in self.workspaces.values() if w["output"] == output and w["idx"] == 2), None)

    def on_window(self, window):
        new = window["id"] not in self.seen
        self.seen.add(window["id"])
        if self.home is None or window["workspace_id"] is None:
            return
        there = window["workspace_id"] == self.home
        target = None
        if is_vm(window):
            target = None if there else self.home
        elif new and there and not window["is_floating"] and window["app_id"] != "virt-manager":
            target = self.elsewhere()
        if target is not None:
            action("MoveWindowToWorkspace", window_id=window["id"], reference={"Id": target}, focus=True)

    def run(self):
        with socket.socket(socket.AF_UNIX) as s:
            s.connect(PATH)
            s.sendall(b'"EventStream"\n')
            for line in s.makefile():
                for kind, data in json.loads(line).items():
                    if kind == "WorkspacesChanged":
                        self.on_workspaces(data["workspaces"])
                    elif kind == "WindowsChanged":
                        self.seen |= {w["id"] for w in data["windows"]}
                        for window in data["windows"]:
                            self.on_window(window)
                    elif kind == "WindowOpenedOrChanged":
                        self.on_window(data["window"])
                    elif kind == "WindowClosed":
                        self.seen.discard(data["id"])


if __name__ == "__main__":
    Keeper().run()
