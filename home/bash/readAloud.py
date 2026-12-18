#!/usr/bin/env python3
"""readaloud: read text aloud with Piper, with real playback controls.

Usage:
  readaloud.py [file]            read a file
  some-command | readaloud.py    read stdin
  readaloud.py                   read the clipboard (needs wl-paste or xclip)

Keys:  space pause/resume   n next sentence   p previous sentence
       + / -  faster/slower (applies from the next sentence)
       r restart            q quit

Env:   PIPER_VOICE=/path/to/voice.onnx   (default: ~/.local/share/piper/en_US-lessac-medium.onnx)
"""
import os, re, shutil, signal, subprocess, sys, tempfile, termios, threading, tty, select

VOICE = os.environ.get("PIPER_VOICE", os.path.expanduser("~/.local/share/piper/en_US-lessac-medium.onnx"))

def get_text():
    if len(sys.argv) > 1:
        return open(sys.argv[1], encoding="utf-8").read()
    if not sys.stdin.isatty():
        return sys.stdin.read()
    for cmd in (["wl-paste", "-n"], ["xclip", "-o", "-selection", "clipboard"]):
        if shutil.which(cmd[0]):
            return subprocess.run(cmd, capture_output=True, text=True).stdout
    sys.exit("No input: pass a file, pipe text, or install wl-clipboard/xclip.")

def split_sentences(text):
    text = re.sub(r"```.*?```", " code block. ", text, flags=re.S)   # skip code blocks
    text = re.sub(r"[*_`#>]+", "", text)                              # strip markdown marks
    text = re.sub(r"\s+", " ", text).strip()
    parts = re.split(r"(?<=[.!?])\s+", text)
    return [p for p in parts if p]

def player():
    for p in (["pw-play"], ["paplay"], ["aplay", "-q"]):
        if shutil.which(p[0]):
            return p
    sys.exit("No audio player found (pw-play, paplay or aplay).")

class Reader:
    def __init__(self, sentences):
        self.s = sentences
        self.i = 0
        self.speed = 1.0            # 1.0 normal; piper length_scale = 1/speed
        self.paused = False
        self.proc = None
        self.tmp = tempfile.mkdtemp(prefix="readaloud-")
        self.cache = {}
        self.lock = threading.Lock()
        self.jump = None            # set by key handler to interrupt playback
        self.quit = False
        self.play_cmd = player()

    def synth(self, idx):
        key = (idx, round(self.speed, 2))
        with self.lock:
            if key in self.cache:
                return self.cache[key]
        path = os.path.join(self.tmp, f"{idx}-{key[1]}.wav")
        subprocess.run(
            ["piper", "--model", VOICE, "--length_scale", str(1 / self.speed), "--output_file", path],
            input=self.s[idx], text=True, capture_output=True, check=True)
        with self.lock:
            self.cache[key] = path
        return path

    def prefetch(self, idx):
        if idx < len(self.s):
            threading.Thread(target=lambda: self.synth(idx), daemon=True).start()

    def status(self):
        state = "paused" if self.paused else "playing"
        line = f"\r\x1b[K[{self.i + 1}/{len(self.s)}] {self.speed:.2f}x {state}  {self.s[self.i][:70]}"
        sys.stdout.write(line); sys.stdout.flush()

    def run(self):
        while not self.quit and self.i < len(self.s):
            self.status()
            path = self.synth(self.i)
            self.prefetch(self.i + 1)
            self.jump = None
            self.proc = subprocess.Popen(self.play_cmd + [path], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if self.paused:
                self.proc.send_signal(signal.SIGSTOP)
            self.proc.wait()
            if self.quit:
                break
            self.i = self.jump if self.jump is not None else self.i + 1
        self.status() if self.i < len(self.s) else print("\nDone.")

    # --- controls, called from the key thread ---
    def toggle_pause(self):
        self.paused = not self.paused
        if self.proc and self.proc.poll() is None:
            self.proc.send_signal(signal.SIGSTOP if self.paused else signal.SIGCONT)
        self.status()

    def go(self, idx):
        self.jump = max(0, min(idx, len(self.s) - 1))
        if self.proc and self.proc.poll() is None:
            if self.paused:
                self.proc.send_signal(signal.SIGCONT)
            self.proc.terminate()

    def change_speed(self, delta):
        self.speed = max(0.5, min(2.5, self.speed + delta))
        self.status()

    def stop(self):
        self.quit = True
        if self.proc and self.proc.poll() is None:
            self.proc.send_signal(signal.SIGCONT)
            self.proc.terminate()

def keys(r):
    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    try:
        tty.setcbreak(fd)
        while not r.quit:
            if select.select([sys.stdin], [], [], 0.2)[0]:
                c = sys.stdin.read(1)
                if c == " ": r.toggle_pause()
                elif c == "n": r.go(r.i + 1)
                elif c == "p": r.go(r.i - 1)
                elif c == "r": r.go(0)
                elif c in "+=": r.change_speed(0.1)
                elif c in "-_": r.change_speed(-0.1)
                elif c == "q": r.stop()
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)

def main():
    if not os.path.exists(VOICE):
        sys.exit(f"Voice not found: {VOICE}\nSee the setup notes for where to download one.")
    sentences = split_sentences(get_text())
    if not sentences:
        sys.exit("Nothing to read.")
    r = Reader(sentences)
    # stdin may have been a pipe; reattach the terminal for key input
    if not sys.stdin.isatty():
        sys.stdin = open("/dev/tty")
    t = threading.Thread(target=keys, args=(r,), daemon=True)
    t.start()
    try:
        r.run()
    finally:
        r.quit = True
        t.join(timeout=1)
        shutil.rmtree(r.tmp, ignore_errors=True)
        print()

if __name__ == "__main__":
    main()
