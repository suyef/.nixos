"""Folio's tmux workspace commands, using fzf and the standard library."""
import fcntl
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tomllib
from datetime import datetime, timezone
from pathlib import Path

home = Path.home()
config = Path(os.getenv("XDG_CONFIG_HOME", home / ".config")) / "ws/config.toml"
state = Path(os.getenv("XDG_STATE_HOME", home / ".local/state")) / "ws/state.json"
settings = tomllib.loads(config.read_text())
workspace = settings["workspace"]
root = Path(workspace["root"]).expanduser()
windows = sorted(settings["session"]["windows"], key=lambda w: w["index"])


def projects():
    for directory, dirs, _ in os.walk(root):
        path = Path(directory)
        if path != root and (path / ".git").exists():
            dirs.clear()
            yield str(path.relative_to(root))
        elif len(path.relative_to(root).parts) >= workspace["max_depth"]:
            dirs.clear()
        else:
            dirs[:] = sorted(d for d in dirs if not d.startswith(".") and d not in workspace["ignore"])


def history():
    return json.loads(state.read_text()) if state.exists() else {"version": 1, "recent": {}}


def remember(project):
    state.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    with state.with_suffix(".json.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = history()
        data["recent"][project] = datetime.now(timezone.utc).isoformat()
        tmp = state.with_suffix(".tmp")
        tmp.write_text(json.dumps(data))
        tmp.replace(state)


def tmux(*args):
    subprocess.run(["tmux", *args], check=True)


def sessions():
    result = subprocess.run(
        ["tmux", "list-sessions", "-F", "#{session_name}\t#{session_path}"],
        text=True, capture_output=True,
    )
    return dict(line.split("\t", 1) for line in result.stdout.splitlines())


def pick(items, prompt):
    if not items:
        sys.exit(0)
    rows = [f"{i}\t{label}" for i, label in enumerate(items)]
    choice = subprocess.run(
        ["fzf", "--no-multi", "--delimiter=\\t", "--with-nth=2..", "--prompt", prompt],
        input="\n".join(rows), text=True, stdout=subprocess.PIPE,
    )
    if choice.returncode in (1, 130):
        sys.exit(0)
    choice.check_returncode()
    return list(items.values())[int(choice.stdout.split("\t", 1)[0])]


def switch(name):
    tmux("switch-client" if os.getenv("TMUX") else "attach-session", "-t", "=" + name)


def open_project(project, active):
    path = str(root / project)
    name = next((s for s, cwd in active.items() if cwd == path), None)
    if name is None:
        name = "ws-" + hashlib.sha256(project.encode()).hexdigest()[:12]
        if name in active:
            sys.exit(f"ws: session {name} already belongs to another directory")
        for i, window in enumerate(windows):
            target = f"{name}:{window['index']}"
            args = ["new-window", "-d", "-t", target] if i else ["new-session", "-d", "-s", name]
            tmux(*args, "-c", path, "-n", window["name"], window["command"])
        tmux("set-option", "-t", "=" + name, "@ws-title", Path(project).name)
    remember(project)
    switch(name)


def main(args):
    match args:
        case ["back", *client] if len(client) <= 1:
            tmux("switch-client", "-l", *(["-c", *client] if client else []))
        case ["scratchpad"]:
            if "scratchpad" not in sessions():
                tmux("new-session", "-d", "-s", "scratchpad", "-c", str(home))
            switch("scratchpad")
        case ["kill"]:
            name = pick({name: name for name in sessions()}, "Kill session > ")
            tmux("kill-session", "-t", "=" + name)
        case ["doctor"]:
            for tool in ["tmux", "fzf", "fish", "nvim", "file-manager", "yazi", "git"]:
                if not shutil.which(tool):
                    sys.exit(f"ws: missing {tool}")
            if not root.is_dir():
                sys.exit(f"ws: no workspace at {root}")
            print(f"{config}: {len(list(projects()))} projects under {root}")
        case ["open", project]:
            if project not in projects():
                sys.exit(f"ws: no project {project!r} under {root}")
            open_project(project, sessions())
        case []:
            active = sessions()
            recent = history()["recent"]
            choices = {f"session  {name}  {cwd}": (name, cwd) for name, cwd in active.items()}
            for project in sorted(projects(), key=lambda p: recent.get(p, ""), reverse=True):
                if str(root / project) not in active.values():
                    choices["project  " + project] = (None, project)
            name, value = pick(choices, "Workspace > ")
            if name:
                if Path(value).is_relative_to(root):
                    remember(str(Path(value).relative_to(root)))
                switch(name)
            else:
                open_project(value, active)
        case _:
            print("usage: ws [open PROJECT | back [CLIENT] | scratchpad | kill | doctor]")
            return 0 if args in (["help"], ["--help"], ["-h"]) else 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
