#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
phonie-gyro.py — Phoniebox Gyro Control (MPU-6050 -> MPD via `mpc`)
- Reads accelerometer from MPU-6050 (I2C).
- Calibrates bias & neutral base vector on start.
- Low-pass smoothing (EMA), deadband, dwell (press-and-hold) detection.
- Arms/disarms to avoid repeated triggers; re-arms in neutral.
- Optional auto-rebase when very stable for some seconds.
- Actions:
    PITCH+  -> PLAYPAUSE
    PITCH-  -> STOP
    ROLL+   -> NEXT
    ROLL-   -> PREV
- Config file (optional): /etc/phonie-gyro.conf (simple key=value).
"""

import os
import sys
import time
import math
import statistics
import signal
import subprocess
from collections import deque

# ---------- Config (defaults, overridable via /etc/phonie-gyro.conf or env) ----------
CONF_PATH = os.environ.get("PHONIE_GYRO_CONF", "/etc/phonie-gyro.conf")

CFG_DEFAULTS = {
    "lang": "de",                   # "de" oder "en" (nur für wenige Start-Meldungen)
    "i2c_bus": "1",
    "i2c_addr": "0x68",

    "sample_hz": "25",              # Loop-Frequenz (Hz)
    "smooth_alpha": "0.12",         # EMA-Faktor 0..1 (kleiner = stärker glätten)
    "calib_secs": "1.5",            # Dauer der Bias-Kalibrierung in s

    "pitch_threshold_deg": "16",    # Neigungs-Schwelle Pitch (vor/zurück)
    "roll_threshold_deg": "14",     # Neigungs-Schwelle Roll (links/rechts)
    "deadband_deg": "2.5",          # Neutralzone um 0 (relativ zu Base)
    "dwell_ms": "220",              # Haltezeit über Schwelle, bevor Action feuert
    "rearm_on_neutral": "1",        # 1=automatisch wieder scharf, wenn neutral

    "axis_guard_ratio": "0.55",     # andere Achse muss < ratio * Hauptabweichung bleiben
    "post_action_cooldown_ms": "300",

    "auto_rebase_enable": "1",
    "auto_rebase_min_sec": "6",     # min. stabile Zeit für Auto-Rebase
    "auto_rebase_std_deg": "1.8",   # max. Std-Abweichung (Pitch/Roll) für Auto-Rebase

    "mpc_bin": "/usr/bin/mpc"
}

# ---------- Minimal INI-like parser (key=value, no sections) ----------
def load_config(path):
    cfg = CFG_DEFAULTS.copy()
    try:
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                s = line.strip()
                if not s or s.startswith("#") or "=" not in s:
                    continue
                k, v = s.split("=", 1)
                k = k.strip()
                v = v.strip()
                if k in cfg:
                    cfg[k] = v
    except FileNotFoundError:
        pass
    # ENV overrides (optional)
    for k in list(cfg.keys()):
        envk = f"PHONIE_GYRO_{k.upper()}"
        if envk in os.environ:
            cfg[k] = os.environ[envk]
    return cfg

CFG = load_config(CONF_PATH)

# typed helpers
def as_int(k):   return int(str(CFG[k]).strip(), 0) if str(CFG[k]).strip().startswith("0x") else int(float(CFG[k]))
def as_float(k): return float(CFG[k])

LANG = CFG["lang"].lower()
I2C_BUS  = as_int("i2c_bus")
I2C_ADDR = int(CFG["i2c_addr"], 16) if CFG["i2c_addr"].startswith("0x") else int(CFG["i2c_addr"])

SAMPLE_HZ   = as_float("sample_hz")
DT          = max(0.01, 1.0 / max(5.0, SAMPLE_HZ))
ALPHA       = max(0.01, min(0.99, as_float("smooth_alpha")))
CALIB_SECS  = max(0.5, as_float("calib_secs"))

PITCH_THR   = as_float("pitch_threshold_deg")
ROLL_THR    = as_float("roll_threshold_deg")
DEADBAND    = as_float("deadband_deg")
DWELL_MS    = int(as_float("dwell_ms"))
REARM_NEUT  = as_int("rearm_on_neutral") == 1

AXIS_GUARD_RATIO = max(0.2, min(0.95, as_float("axis_guard_ratio")))
COOLDOWN_MS      = int(as_float("post_action_cooldown_ms"))

AUTO_REBASE_EN   = as_int("auto_rebase_enable") == 1
AUTO_REBASE_MIN  = max(3.0, as_float("auto_rebase_min_sec"))
AUTO_REBASE_STD  = max(0.5, as_float("auto_rebase_std_deg"))

MPC_BIN      = CFG["mpc_bin"]

# ---------- I2C / MPU-6050 ----------
# Prefer the simple 'mpu6050' lib if available, else fall back to raw smbus2 reads.
class MPU6050:
    def __init__(self, bus=1, address=0x68):
        self.bus_id = bus
        self.addr = address
        self._impl = None

        try:
            from mpu6050 import mpu6050
            self._impl = mpu6050(address, bus)
            # wake up (lib should do, but ensure)
            try:
                self._impl.write_reg(0x6B, 0x00)
            except Exception:
                pass
            self.impl_type = "mpu6050-lib"
        except Exception:
            # fallback to smbus2
            from smbus2 import SMBus
            self.bus = SMBus(bus)
            # power management 1 register
            self.bus.write_byte_data(address, 0x6B, 0x00)
            self.impl_type = "smbus2-fallback"

    def get_accel(self):
        if self.impl_type == "mpu6050-lib":
            # returns dict with 'x','y','z' in m/s^2 — some versions return in g; normalize anyway
            a = self._impl.get_accel_data(g=True)  # try g=True; falls back to 'g' units if supported
            # Normalize keys
            ax, ay, az = float(a["x"]), float(a["y"]), float(a["z"])
            return ax, ay, az
        else:
            # raw registers -> convert to g
            def _read_word(reg):
                high = self.bus.read_byte_data(self.addr, reg)
                low  = self.bus.read_byte_data(self.addr, reg+1)
                val  = (high << 8) + low
                if val >= 0x8000:
                    val = -((65535 - val) + 1)
                return val
            # FS_SEL = 0 -> 16384 LSB/g
            ax = _read_word(0x3B) / 16384.0
            ay = _read_word(0x3D) / 16384.0
            az = _read_word(0x3F) / 16384.0
            return float(ax), float(ay), float(az)

# ---------- math helpers ----------
def ema(prev, new, alpha):
    return (1.0 - alpha) * prev + alpha * new

def clamp_angle180(deg):
    # map to [-180, +180]
    d = (deg + 180.0) % 360.0 - 180.0
    return d

def vec_norm(x, y, z):
    n = math.sqrt(x*x + y*y + z*z) or 1.0
    return x/n, y/n, z/n

def gravity_to_pitch_roll(gx, gy, gz):
    # Common convention
    # roll  = atan2(ay, az)
    # pitch = atan2(-ax, sqrt(ay^2 + az^2))
    roll  = math.degrees(math.atan2(gy, gz))
    pitch = math.degrees(math.atan2(-gx, math.sqrt(gy*gy + gz*gz)))
    # keep in [-180..180]
    return clamp_angle180(pitch), clamp_angle180(roll)

# ---------- actions ----------
def mpc(cmd):
    try:
        subprocess.run([MPC_BIN, cmd], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except FileNotFoundError:
        pass

def do_action(kind):
    # Map action to mpc
    if kind == "PLAYPAUSE":
        mpc("toggle")
    elif kind == "STOP":
        mpc("stop")
    elif kind == "NEXT":
        mpc("next")
    elif kind == "PREV":
        mpc("prev")

# ---------- pretty log ----------
def log(msg):
    # journald picks stdout/stderr; keep simple
    print(msg, flush=True)

def L(key_de, key_en=None):
    # minimal i18n for startup lines
    if key_en is None: key_en = key_de
    return key_de if LANG.startswith("de") else key_en

# ---------- main ----------
class GyroDaemon:
    def __init__(self):
        self.mpu = MPU6050(bus=I2C_BUS, address=I2C_ADDR)

        # Smoothed accel (g-units), initialize with first sample later
        self.f_ax = None
        self.f_ay = None
        self.f_az = None

        # Bias (static offsets during calibration)
        self.bias = {"x": 0.0, "y": 0.0, "z": 0.0}

        # Base gravity vector (neutral orientation), normalized
        self.base_g = (0.0, 0.0, 1.0)
        self.pitch0 = 0.0
        self.roll0  = 0.0

        # State
        self.armed = False
        self.neutral = False
        self.last_action_ms = 0

        # Dwell tracking
        self.candidate = None   # tuple: (axis, sign) axis in {"PITCH","ROLL"}, sign in {+1,-1}
        self.cand_start_ms = 0

        # Auto-rebase window
        self.hist_pitch = deque(maxlen=int(AUTO_REBASE_MIN / DT) + 1)
        self.hist_roll  = deque(maxlen=int(AUTO_REBASE_MIN / DT) + 1)
        self.last_auto_rebase = time.time()

        # Heartbeat
        self.last_hb = 0.0
        self.hb_interval = 3.0  # seconds

        # Stop flag
        self._stop = False

    def stop(self, *_):
        self._stop = True

    def now_ms(self):
        return int(time.time() * 1000)

    def read_accel(self):
        ax, ay, az = self.mpu.get_accel()
        # subtract bias
        ax -= self.bias["x"]
        ay -= self.bias["y"]
        az -= self.bias["z"]
        # smooth
        if self.f_ax is None:
            self.f_ax, self.f_ay, self.f_az = ax, ay, az
        else:
            self.f_ax = ema(self.f_ax, ax, ALPHA)
            self.f_ay = ema(self.f_ay, ay, ALPHA)
            self.f_az = ema(self.f_az, az, ALPHA)
        return self.f_ax, self.f_ay, self.f_az

    def calibrate_bias(self):
        log(L("Calibrating… keep device still.", "Calibrating… keep device still."))
        t0 = time.time()
        samples = []
        # let filter settle a bit
        while time.time() - t0 < CALIB_SECS:
            ax, ay, az = self.mpu.get_accel()
            samples.append((ax, ay, az))
            time.sleep(0.01)
        if not samples:
            return
        bx = sum(s[0] for s in samples) / len(samples)
        by = sum(s[1] for s in samples) / len(samples)
        bz = sum(s[2] for s in samples) / len(samples)
        self.bias = {"x": bx, "y": by, "z": bz}
        log(f"Bias: {{'x': {bx:.6f}, 'y': {by:.6f}, 'z': {bz:.6f}}}")

    def set_base_from_current(self, note="INIT"):
        ax, ay, az = self.read_accel()
        gx, gy, gz = vec_norm(ax, ay, az)
        self.base_g = (gx, gy, gz)
        self.pitch0, self.roll0 = gravity_to_pitch_roll(gx, gy, gz)
        log(f"{note} base_g=({gx:.2f},{gy:.2f},{gz:.2f})")

    def heartbeat(self, dP, dR):
        now = time.time()
        if now - self.last_hb >= self.hb_interval:
            self.last_hb = now
            log(f"HB dP={dP:+.1f} dR={dR:+.1f} armed={self.armed} neutral={self.neutral}")

    def maybe_auto_rebase(self):
        if not AUTO_REBASE_EN:
            return
        # only if window full & std small & enough time since last
        if len(self.hist_pitch) < self.hist_pitch.maxlen or len(self.hist_roll) < self.hist_roll.maxlen:
            return
        try:
            stdP = statistics.pstdev(self.hist_pitch)
            stdR = statistics.pstdev(self.hist_roll)
        except statistics.StatisticsError:
            return
        if stdP <= AUTO_REBASE_STD and stdR <= AUTO_REBASE_STD and (time.time() - self.last_auto_rebase) > AUTO_REBASE_MIN:
            # rebase at mean
            p0 = sum(self.hist_pitch) / len(self.hist_pitch)
            r0 = sum(self.hist_roll) / len(self.hist_roll)
            # derive base_g roughly from current filtered g (doesn't need to be exact; angles are set by p0/r0)
            ax, ay, az = self.f_ax, self.f_ay, self.f_az
            if ax is None:
                return
            gx, gy, gz = vec_norm(ax, ay, az)
            self.base_g = (gx, gy, gz)
            self.pitch0, self.roll0 = p0, r0
            self.last_auto_rebase = time.time()
            log(f"Auto-rebase: pitch0={p0:.1f} roll0={r0:.1f} (stdP={stdP:.2f} stdR={stdR:.2f})")
            # after rebase, we consider neutral reached -> arm
            self.armed = True
            self.neutral = True
            log(f"ARM auto    base_g=({gx:.2f},{gy:.2f},{gz:.2f})")

    def decide_candidate(self, dP, dR):
        # Choose axis with strongest normalized deviation, guard against diagonal moves
        absP, absR = abs(dP), abs(dR)
        cand = None
        if absP >= PITCH_THR or absR >= ROLL_THR:
            # prefer the axis exceeding its own threshold more
            p_ratio = absP / max(PITCH_THR, 1e-6)
            r_ratio = absR / max(ROLL_THR, 1e-6)
            if p_ratio >= r_ratio and absR <= AXIS_GUARD_RATIO * absP:
                cand = ("PITCH", 1 if dP > 0 else -1)
            elif r_ratio > p_ratio and absP <= AXIS_GUARD_RATIO * absR:
                cand = ("ROLL",  1 if dR > 0 else -1)
        return cand

    def fire_action(self, axis, sign, dP, dR):
        # Map to action & log
        if axis == "PITCH" and sign > 0:
            act = "PLAYPAUSE"
            why = f"axis=PITCH+ dP={dP:.1f} dR={dR:.1f}"
        elif axis == "PITCH" and sign < 0:
            act = "STOP"
            why = f"axis=PITCH- dP={dP:.1f} dR={dR:.1f}"
        elif axis == "ROLL" and sign > 0:
            act = "NEXT"
            why = f"axis=ROLL+ dP={dP:.1f} dR={dR:.1f}"
        else:
            act = "PREV"
            why = f"axis=ROLL- dP={dP:.1f} dR={dR:.1f}"
        log(f"ACTION {act} {why}")
        do_action(act)
        self.last_action_ms = self.now_ms()
        self.armed = False
        self.neutral = False
        self.candidate = None
        self.cand_start_ms = 0

    def run(self):
        # Signals
        signal.signal(signal.SIGTERM, self.stop)
        signal.signal(signal.SIGINT, self.stop)

        log(L("Starting gyro daemon…", "Starting gyro daemon…"))

        # Calibration & init
        self.calibrate_bias()
        self.set_base_from_current("INIT")

        # Initial arm if neutral
        self.armed = True
        self.neutral = True
        log(f"ARM neutral base_g=({self.base_g[0]:.2f},{self.base_g[1]:.2f},{self.base_g[2]:.2f})")

        # main loop
        while not self._stop:
            loop_t0 = time.time()

            ax, ay, az = self.read_accel()
            gx, gy, gz = vec_norm(ax, ay, az)
            pitch, roll = gravity_to_pitch_roll(gx, gy, gz)

            dP = clamp_angle180(pitch - self.pitch0)
            dR = clamp_angle180(roll  - self.roll0)

            # update history for auto-rebase
            self.hist_pitch.append(dP)
            self.hist_roll.append(dR)

            # neutral detection
            was_neutral = self.neutral
            self.neutral = (abs(dP) <= DEADBAND and abs(dR) <= DEADBAND)

            now_ms = self.now_ms()

            # Cooldown after action
            if now_ms - self.last_action_ms < COOLDOWN_MS:
                self.candidate = None
                self.cand_start_ms = 0
                self.heartbeat(dP, dR)
                # small sleep to keep rate
                time.sleep(max(0, DT - (time.time() - loop_t0)))
                continue

            # Re-arm when neutral (if configured)
            if REARM_NEUT and not self.armed and self.neutral:
                self.armed = True
                # refresh base to current slightly (reduces drift)
                self.set_base_from_current("ARM neutral")

            # Candidate selection & dwell
            cand = self.decide_candidate(dP, dR) if self.armed else None

            if cand is None:
                # reset candidate if we dropped below threshold
                self.candidate = None
                self.cand_start_ms = 0
            else:
                if self.candidate != cand:
                    # new candidate -> start dwell
                    self.candidate = cand
                    self.cand_start_ms = now_ms
                else:
                    # same candidate: check dwell
                    if now_ms - self.cand_start_ms >= DWELL_MS:
                        self.fire_action(cand[0], cand[1], dP, dR)

            # Heartbeat & auto-rebase
            self.heartbeat(dP, dR)
            self.maybe_auto_rebase()

            # keep sample rate
            time.sleep(max(0, DT - (time.time() - loop_t0)))

        log("Exiting.")

# ---------- entry ----------
if __name__ == "__main__":
    try:
        d = GyroDaemon()
        d.run()
    except Exception as e:
        # Make sure we see exceptions in journal
        print(f"ERROR: {e}", file=sys.stderr, flush=True)
        raise
