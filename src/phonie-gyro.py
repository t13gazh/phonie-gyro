#!/usr/bin/env python3
import time, math, subprocess, os, configparser
from collections import deque
from smbus import SMBus

CONF_PATH = "/etc/phonie-gyro.conf"

# ── Defaults (werden von .conf überschrieben) ────────────────────────────────
CFG = {
  # Orientierung
  "orientation.swap_axes": "false",
  "orientation.pitch_sign": "1",
  "orientation.roll_sign": "1",

  # Gesten & Tuning
  "gestures.roll_trig": "12",
  "gestures.pitch_trig": "14",
  "gestures.axis_margin": "6",
  "gestures.gesture_dwell_ms": "260",
  "gestures.debounce_ms": "800",
  "gestures.neutral_deg": "10",
  "gestures.neutral_dwell_ms": "400",
  "gestures.warmup_ms": "2000",
  # re-arm: neutral_only | neutral+stable
  "gestures.rearm_mode": "neutral_only",

  # Filter & Stabilität
  "filter.loop_hz": "25",
  "filter.alpha": "0.16",
  "filter.stable_window_ms": "1200",
  "filter.step_max_deg": "0.8",
  "filter.g_min": "0.7",
  "filter.g_max": "1.3",

  # Logging
  "logging.heartbeat_ms": "3000",
  "logging.csv_path": "",

  # Extras (optional)
  "extras.shuffle_on_roll_long": "false"
}

def _as_bool(s): return str(s).strip().lower() in ("1","true","yes","y","on")
def _get(section, key, cast=str):
    full = f"{section}.{key}"
    v = CFG[full]
    if cast is bool: return _as_bool(v)
    return cast(v)

def load_config():
    if not os.path.exists(CONF_PATH):
        return
    cp = configparser.ConfigParser()
    cp.read(CONF_PATH)
    for sec in cp.sections():
        for k,v in cp.items(sec):
            full = f"{sec}.{k}".lower()
            if full in CFG: CFG[full] = v

# ── I2C / MPU6050 ───────────────────────────────────────────────────────────
MPU_ADDR=0x68; PWR_MGMT_1=0x6B; SMPLRT_DIV=0x19; CONFIG=0x1A; GYRO_CONFIG=0x1B; ACCEL_CONFIG=0x1C; ACCEL_XOUT_H=0x3B
ACCEL_SENS=16384.0
bus=SMBus(1)
def i2c_write(r,v): bus.write_byte_data(MPU_ADDR,r,v)
def i2c_read_block(r,n): return bus.read_i2c_block_data(MPU_ADDR,r,n)
def mpu_init():
    i2c_write(PWR_MGMT_1,0x00); time.sleep(0.05)
    i2c_write(SMPLRT_DIV,0x07); i2c_write(CONFIG,0x02)
    i2c_write(GYRO_CONFIG,0x00); i2c_write(ACCEL_CONFIG,0x00)
def read_accel():
    d=i2c_read_block(ACCEL_XOUT_H,6)
    def i16(h,l): v=(h<<8)|l; return v-65536 if v&0x8000 else v
    ax=i16(d[0],d[1])/ACCEL_SENS; ay=i16(d[2],d[3])/ACCEL_SENS; az=i16(d[4],d[5])/ACCEL_SENS
    return ax, ay, az

# ── Math helpers ────────────────────────────────────────────────────────────
def mpc(args):
    subprocess.run(["/usr/bin/mpc"]+args, check=False,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
def now_ms(): return int(time.time()*1000)
def norm(v):
    x,y,z=v; n=(x*x+y*y+z*z)**0.5
    return (x/n,y/n,z/n) if n>0 else (0.0,0.0,0.0)
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def cross(a,b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def clamp(x, lo, hi): return lo if x<lo else hi if x>hi else x
def angle_about_axis(a, g0, g):
    num = dot(a, cross(g0, g))
    den = clamp(dot(g0, g), -1.0, 1.0)
    return math.degrees(math.atan2(num, den))

# ── CSV logging ─────────────────────────────────────────────────────────────
csv_enabled=False
def csv_init(path):
    global csv_enabled
    if not path: return
    try:
        if not os.path.exists(path):
            with open(path,"w") as f:
                f.write("ts_ms,dpitch,droll,armed,neutral,axis,evt\n")
        csv_enabled=True
    except Exception:
        csv_enabled=False
def csv_write(path, ts, dp, dr, armed, neutral, axis="", evt=""):
    if not csv_enabled: return
    try:
        with open(path,"a") as f:
            f.write(f"{ts},{dp:.2f},{dr:.2f},{int(armed)},{int(neutral)},{axis},{evt}\n")
    except Exception:
        pass

def main():
    # Config laden
    load_config()

    # Konfig-Aliase
    SWAP_AXES   = _get("orientation","swap_axes", bool)
    PITCH_SIGN  = _get("orientation","pitch_sign", int)
    ROLL_SIGN   = _get("orientation","roll_sign", int)

    ROLL_TRIG        = _get("gestures","roll_trig", int)
    PITCH_TRIG       = _get("gestures","pitch_trig", int)
    AXIS_MARGIN      = _get("gestures","axis_margin", int)
    GESTURE_DWELL_MS = _get("gestures","gesture_dwell_ms", int)
    DEBOUNCE_MS      = _get("gestures","debounce_ms", int)
    NEUTRAL_DEG      = _get("gestures","neutral_deg", int)
    NEUTRAL_DWELL_MS = _get("gestures","neutral_dwell_ms", int)
    WARMUP_MS        = _get("gestures","warmup_ms", int)
    REARM_MODE       = _get("gestures","rearm_mode", str).strip().lower()

    LOOP_HZ          = _get("filter","loop_hz", int)
    ALPHA            = _get("filter","alpha", float)
    STABLE_WINDOW_MS = _get("filter","stable_window_ms", int)
    STEP_MAX_DEG     = _get("filter","step_max_deg", float)
    G_MIN            = _get("filter","g_min", float)
    G_MAX            = _get("filter","g_max", float)

    HEARTBEAT_MS     = _get("logging","heartbeat_ms", int)
    CSV_PATH         = _get("logging","csv_path", str)

    # State
    last_action_ts=0
    armed=False
    f_ax=f_ay=f_az=0.0
    base_g=(0.0,0.0,1.0)
    neutral_since=None
    over_roll_pos_since=over_roll_neg_since=None
    over_pitch_pos_since=over_pitch_neg_since=None

    speed_len = max(1, int((STABLE_WINDOW_MS/1000.0)*LOOP_HZ))
    stepP_hist = deque(maxlen=speed_len)
    stepR_hist = deque(maxlen=speed_len)
    prev_dp = prev_dr = None

    csv_init(CSV_PATH)

    print("Starting gyro daemon…", flush=True)
    try: mpu_init()
    except Exception as e:
        print("I2C init error:", e, flush=True); time.sleep(0.5)

    # Kalibrierung: base_g = Mittelwert (normiert). Kein Bias-Abzug.
    print("Calibrating… keep device still.", flush=True)
    sx=sy=sz=0.0; N=200
    for _ in range(N):
        ax,ay,az=read_accel(); sx+=ax; sy+=ay; sz+=az; time.sleep(0.005)
    mean=(sx/N, sy/N, sz/N)
    base_g = norm(mean)
    print(f"INIT base_g=({base_g[0]:.2f},{base_g[1]:.2f},{base_g[2]:.2f})", flush=True)
    f_ax,f_ay,f_az = mean

    axis_pitch=(1.0,0.0,0.0)
    axis_roll =(0.0,1.0,0.0)

    start_ts=now_ms()
    last_hb=now_ms()
    armed=False
    neutral_since=now_ms()
    print(f"ARM neutral base_g=({base_g[0]:.2f},{base_g[1]:.2f},{base_g[2]:.2f})", flush=True)
    armed=True

    def action(name, dp=None, dr=None, axis=""):
        nonlocal last_action_ts, armed
        t = now_ms()
        if t - last_action_ts < DEBOUNCE_MS: return
        last_action_ts = t
        armed=False
        if   name=="NEXT":      mpc(["next"])
        elif name=="PREV":      mpc(["prev"])
        elif name=="PLAYPAUSE": mpc(["toggle"])
        elif name=="STOP":      mpc(["stop"])
        print(f"ACTION {name} axis={axis} dP={0 if dp is None else round(dp,1)} dR={0 if dr is None else round(dr,1)}", flush=True)
        csv_write(CSV_PATH, t, dp or 0.0, dr or 0.0, armed, False, axis, name)

    while True:
        # read + filter
        try: ax,ay,az=read_accel()
        except Exception: time.sleep(0.05); continue
        f_ax = ALPHA*ax + (1-ALPHA)*f_ax
        f_ay = ALPHA*ay + (1-ALPHA)*f_ay
        f_az = ALPHA*az + (1-ALPHA)*f_az

        mag = (f_ax*f_ax + f_ay*f_ay + f_az*f_az) ** 0.5
        if not (G_MIN <= mag <= G_MAX):
            time.sleep(1.0/LOOP_HZ); continue

        g = (f_ax/mag, f_ay/mag, f_az/mag)

        dp = angle_about_axis(axis_pitch, base_g, g)
        dr = angle_about_axis(axis_roll , base_g, g)
        if SWAP_AXES: dp,dr = dr,dp
        dp *= PITCH_SIGN
        dr *= ROLL_SIGN

        # Schrittgrößen
        if prev_dp is None: prev_dp=dp
        if prev_dr is None: prev_dr=dr
        stepP = abs(dp - prev_dp); stepR = abs(dr - prev_dr)
        prev_dp, prev_dr = dp, dr
        stepP_hist.append(stepP); stepR_hist.append(stepR)

        # Neutral / Re-Arm
        in_neutral = (abs(dp) <= NEUTRAL_DEG and abs(dr) <= NEUTRAL_DEG)
        t = now_ms()
        if in_neutral:
            neutral_since = neutral_since or t
        else:
            neutral_since = None

        if not armed:
            # neutral-only
            if neutral_since and (t - neutral_since >= NEUTRAL_DWELL_MS):
                base_g = g
                armed=True
                stepP_hist.clear(); stepR_hist.clear(); prev_dp=dp; prev_dr=dr
                print(f"ARM neutral base_g=({base_g[0]:.2f},{base_g[1]:.2f},{base_g[2]:.2f})", flush=True)
            # optional: neutral+stable
            elif REARM_MODE == "neutral+stable":
                if len(stepP_hist)==stepP_hist.maxlen and max(stepP_hist)<=STEP_MAX_DEG and max(stepR_hist)<=STEP_MAX_DEG:
                    base_g = g
                    armed=True
                    stepP_hist.clear(); stepR_hist.clear(); prev_dp=dp; prev_dr=dr
                    print(f"ARM auto    base_g=({base_g[0]:.2f},{base_g[1]:.2f},{base_g[2]:.2f})", flush=True)

        # Achsen-Dominanz
        absP, absR = abs(dp), abs(dr)
        axis=None
        if absR >= ROLL_TRIG and (absR - absP) >= AXIS_MARGIN:
            axis = "ROLL+" if dr>0 else "ROLL-"
        elif absP >= PITCH_TRIG and (absP - absR) >= AXIS_MARGIN:
            axis = "PITCH+" if dp>0 else "PITCH-"

        # Gesten
        if armed and axis and (t - start_ts >= WARMUP_MS):
            if axis=="ROLL+":
                globals().setdefault('over_roll_pos_since', None)
                globals().setdefault('over_roll_neg_since', None)
                globals()['over_roll_pos_since'] = globals()['over_roll_pos_since'] or t
                globals()['over_roll_neg_since'] = None
                if t - globals()['over_roll_pos_since'] >= GESTURE_DWELL_MS: action("NEXT", dp, dr, axis)
            elif axis=="ROLL-":
                globals()['over_roll_neg_since'] = globals().get('over_roll_neg_since') or t
                globals()['over_roll_pos_since'] = None
                if t - globals()['over_roll_neg_since'] >= GESTURE_DWELL_MS: action("PREV", dp, dr, axis)
            elif axis=="PITCH+":
                globals().setdefault('over_pitch_pos_since', None)
                globals().setdefault('over_pitch_neg_since', None)
                globals()['over_pitch_pos_since'] = globals()['over_pitch_pos_since'] or t
                globals()['over_pitch_neg_since'] = None
                if t - globals()['over_pitch_pos_since'] >= GESTURE_DWELL_MS: action("PLAYPAUSE", dp, dr, axis)
            elif axis=="PITCH-":
                globals()['over_pitch_neg_since'] = globals().get('over_pitch_neg_since') or t
                globals()['over_pitch_pos_since'] = None
                if t - globals()['over_pitch_neg_since'] >= GESTURE_DWELL_MS: action("STOP", dp, dr, axis)
        else:
            globals()['over_roll_pos_since'] = globals()['over_roll_neg_since'] = None
            globals()['over_pitch_pos_since'] = globals()['over_pitch_neg_since'] = None

        # HB
        if t - last_hb >= HEARTBEAT_MS:
            last_hb = t
            print(f"HB dP={round(dp,1)} dR={round(dr,1)} armed={armed} neutral={bool(in_neutral)}", flush=True)

        time.sleep(1.0/LOOP_HZ)

if __name__=="__main__":
    main()
