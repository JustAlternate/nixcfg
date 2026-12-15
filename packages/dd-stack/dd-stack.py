#!/usr/bin/env python3
"""Dungeon Defenders 1 tower-stacking macro for Hyprland/NixOS.

AHK equivalent:  ^6:: SendInput {6}{Space}
Listens on evdev (reads /dev/input directly, works on Wayland) and injects
tower-key + Space through a pre-opened uinput keyboard (sub-ms, no subprocess
per keypress). Gate: only fires while a matching window is focused.
"""
import argparse, glob, json, os, select, subprocess, sys, threading, time

from evdev import InputDevice, UInput, ecodes

DIGITS = {  # evdev code -> (digit char, xkb name)
    ecodes.KEY_1: ("1", "1"), ecodes.KEY_2: ("2", "2"), ecodes.KEY_3: ("3", "3"),
    ecodes.KEY_4: ("4", "4"), ecodes.KEY_5: ("5", "5"), ecodes.KEY_6: ("6", "6"),
    ecodes.KEY_7: ("7", "7"), ecodes.KEY_8: ("8", "8"), ecodes.KEY_9: ("9", "9"),
    ecodes.KEY_0: ("0", "0"),
}
CTRL = {ecodes.KEY_LEFTCTRL, ecodes.KEY_RIGHTCTRL}


def find_keyboards():
    paths = {}
    for p in glob.glob("/dev/input/by-path/*-event-kbd"):
        paths[os.path.realpath(p)] = p
    if not paths:
        for p in glob.glob("/dev/input/event*"):
            try:
                d = InputDevice(p)
            except Exception:
                continue
            caps = d.capabilities()
            if ecodes.KEY_SPACE in caps.get(ecodes.EV_KEY, []) and ecodes.KEY_A in caps.get(ecodes.EV_KEY, []):
                paths[os.path.realpath(p)] = p
    devs = []
    for real in sorted(paths):
        try:
            d = InputDevice(real)
        except Exception as e:
            print(f"skip {real}: {e}", file=sys.stderr); continue
        if d.name == "dd-stack":
            continue
        devs.append(d)
    return devs


class Injector:
    def __init__(self, backend, mode, gap_ms, with_shift=False):
        self.backend, self.mode, self.gap = backend, mode, gap_ms / 1000.0
        self.with_shift = with_shift
        self.ui = None
        if backend == "uinput":
            codes = list(DIGITS) + [ecodes.KEY_SPACE]
            if with_shift:
                codes.append(ecodes.KEY_LEFTSHIFT)
            self.ui = UInput({ecodes.EV_KEY: codes}, name="dd-stack")

    def _shift_hold(self, code):
        sh = ecodes.KEY_LEFTSHIFT
        if self.with_shift: self.ui.write(ecodes.EV_KEY, sh, 1); self.ui.syn()
        self._tap(code)
        if self.with_shift: self.ui.write(ecodes.EV_KEY, sh, 0); self.ui.syn()

    def _tap(self, code):
        self.ui.write(ecodes.EV_KEY, code, 1); self.ui.syn()
        if self.gap: time.sleep(self.gap)
        self.ui.write(ecodes.EV_KEY, code, 0); self.ui.syn()

    def fire(self, code):
        ch, xkb = DIGITS[code]
        if self.backend == "uinput":
            sh = ecodes.KEY_LEFTSHIFT
            if self.mode == "simultaneous":
                if self.with_shift: self.ui.write(ecodes.EV_KEY, sh, 1)
                self.ui.write(ecodes.EV_KEY, code, 1)
                self.ui.write(ecodes.EV_KEY, ecodes.KEY_SPACE, 1); self.ui.syn()
                self.ui.write(ecodes.EV_KEY, code, 0)
                self.ui.write(ecodes.EV_KEY, ecodes.KEY_SPACE, 0)
                if self.with_shift: self.ui.write(ecodes.EV_KEY, sh, 0)
                self.ui.syn()
            elif self.mode == "seq-space2":
                self._shift_hold(code); self._tap(ecodes.KEY_SPACE); self._tap(ecodes.KEY_SPACE)
            else:  # sequential
                self._shift_hold(code); self._tap(ecodes.KEY_SPACE)
        elif self.backend == "wtype":
            subprocess.run(["wtype", "-k", xkb, "-k", "space"], check=False)
        elif self.backend == "sendshortcut":
            subprocess.run(["hyprctl", "dispatch", f"sendshortcut ,{xkb},"], check=False)
            subprocess.run(["hyprctl", "dispatch", "sendshortcut ,space,"], check=False)
        elif self.backend == "ydotool":
            subprocess.run(["ydotool", "key", f"{code}:1", f"{ecodes.KEY_SPACE}:1",
                            f"{code}:0", f"{ecodes.KEY_SPACE}:0"], check=False)
        return ch

    def close(self):
        if self.ui: self.ui.close()


class FocusGate:
    """Polls hyprctl activewindow in a thread; cached value, zero per-key latency."""
    def __init__(self, needles):
        self.needles = needles
        self.label = ""
        self.ok = not needles
        threading.Thread(target=self._loop, daemon=True).start()

    def _loop(self):
        while True:
            try:
                out = subprocess.run(["hyprctl", "-j", "activewindow"],
                                     capture_output=True, text=True, timeout=2).stdout
                w = json.loads(out or "{}")
                self.label = f"{w.get('class','')} / {w.get('title','')} / {w.get('initialClass','')}"
                low = self.label.lower()
                self.ok = any(n in low for n in self.needles)
            except Exception:
                self.ok = False
            time.sleep(0.25)


def main():
    if sys.argv[1:2] == ["run"]:
        # Steam launch wrapper: daemon lives only while the game runs.
        # Usage (Steam launch options): dd-stack run %command%
        cmd = sys.argv[2:]
        if not cmd:
            print("dd-stack run: no command given", file=sys.stderr)
            return 2
        daemon = subprocess.Popen([sys.executable, os.path.abspath(__file__), "--with-shift"])
        try:
            rc = subprocess.call(cmd)
        finally:
            daemon.terminate()
            try:
                daemon.wait(timeout=5)
            except Exception:
                daemon.kill()
        return rc
    ap = argparse.ArgumentParser()
    ap.add_argument("--backend", choices=["uinput", "wtype", "sendshortcut", "ydotool"], default="uinput")
    ap.add_argument("--mode", choices=["simultaneous", "sequential", "seq-space2"], default="simultaneous")
    ap.add_argument("--gap-ms", type=float, default=0.0, help="delay between digit and space taps (sequential modes)")
    ap.add_argument("--with-shift", action="store_true", help="AZERTY: hold Shift while tapping digit position so it yields a numeral (uinput backend)")
    ap.add_argument("--match", default="dungeon dundef steam_app_65800", help="space-separated substrings of focused window class/title; empty = always")
    ap.add_argument("--no-focus-check", action="store_true")
    ap.add_argument("--toggle-key", default="F9", help="evdev KEY_ name prefix, e.g. F9")
    ap.add_argument("--dry-run", action="store_true", help="log instead of injecting")
    ap.add_argument("--test-inject", metavar="DIGIT", help="fire one injection for DIGIT (0-9) and exit")
    ap.add_argument("--once", action="store_true", help="exit after first trigger (testing)")
    ap.add_argument("--verbose", action="store_true", help="log every Ctrl/Shift/digit key event")
    a = ap.parse_args()

    inj = Injector(a.backend, a.mode, a.gap_ms, a.with_shift)
    if a.test_inject:
        time.sleep(1)  # let libinput enumerate the new uinput device first
        code = [c for c, (ch, _) in DIGITS.items() if ch == a.test_inject][0]
        t = time.perf_counter(); inj.fire(code)
        print(f"injected {a.test_inject}+Space via {a.backend}/{a.mode} in {(time.perf_counter()-t)*1000:.2f}ms", flush=True)
        time.sleep(2)  # device must live long enough for libinput to enumerate it
        inj.close(); return

    gate = None if a.no_focus_check else FocusGate([m for m in a.match.lower().split() if m])
    toggle_code = getattr(ecodes, "KEY_" + a.toggle_key, ecodes.KEY_F9)
    devs = find_keyboards()
    print(f"listening on {[d.name for d in devs]} backend={a.backend} mode={a.mode} dry={a.dry_run}", flush=True)
    enabled = True
    ctrl_by_fd = {}
    fired = blocked = 0
    fds = {d.fd: d for d in devs}
    try:
        while fds:
            r, _, _ = select.select(list(fds), [], [], 1.0)
            for fd in r:
                for ev in fds[fd].read():
                    if ev.type != ecodes.EV_KEY:
                        continue
                    if a.verbose and (ev.code in CTRL or ev.code in DIGITS or ev.code in (ecodes.KEY_LEFTSHIFT, ecodes.KEY_RIGHTSHIFT)):
                        print(f"key {fds[fd].name} code={ev.code} val={ev.value} ctrl_any={any(ctrl_by_fd.values())}", flush=True)
                    if ev.code in CTRL:
                        if ev.value != 2:  # ignore autorepeat, it must not clear held state
                            ctrl_by_fd[fd] = ev.value == 1
                    elif ev.code == toggle_code and ev.value == 1:
                        enabled = not enabled
                        print(f"[{time.strftime('%H:%M:%S')}] {'ENABLED' if enabled else 'DISABLED'} (toggle)", flush=True)
                    elif any(ctrl_by_fd.values()) and ev.code in DIGITS and ev.value == 1:
                        t = time.perf_counter()
                        if not enabled or (gate and not gate.ok):
                            blocked += 1
                            print(f"blocked digit={DIGITS[ev.code][0]} enabled={enabled} focus={gate.label if gate else '-'}", flush=True)
                            continue
                        if a.dry_run:
                            print(f"DRY digit={DIGITS[ev.code][0]}+Space focus={gate.label if gate else '-'}", flush=True)
                        else:
                            inj.fire(ev.code)
                        fired += 1
                        print(f"fired digit={DIGITS[ev.code][0]}+Space in {(time.perf_counter()-t)*1000:.2f}ms total={fired} blocked={blocked}", flush=True)
                        if a.once:
                            print("once: exiting"); return
    except KeyboardInterrupt:
        pass
    finally:
        inj.close()
        print(f"done fired={fired} blocked={blocked}")


if __name__ == "__main__":
    sys.exit(main() or 0)
