#!/usr/bin/env python3
"""One JSON line describing network state for the dash Network tab.

Read-only: nmcli queries, /sys counters and `tailscale status`. Pass --rescan
to ask NetworkManager for a fresh Wi-Fi scan first (the dash does that once
when the tab opens).
"""
import json
import re
import subprocess
import sys


def run(*cmd, timeout=6):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout
    except Exception:
        return ""


def fields(line):
    """Split an `nmcli -t` line on unescaped colons, then unescape."""
    parts = re.split(r"(?<!\\):", line)
    return [p.replace("\\:", ":").replace("\\\\", "\\") for p in parts]


def read_int(path):
    try:
        with open(path) as f:
            return int(f.read().strip())
    except Exception:
        return 0


def main():
    if "--rescan" in sys.argv:
        run("nmcli", "device", "wifi", "rescan", timeout=8)

    out = {"wifiEnabled": run("nmcli", "-t", "radio", "wifi").strip() == "enabled"}

    # Devices
    wifi_dev, eth = None, {"device": None, "state": "unavailable"}
    for line in run("nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device").splitlines():
        dev, typ, state, conn = (fields(line) + ["", "", "", ""])[:4]
        if typ == "wifi" and wifi_dev is None:
            wifi_dev = {"device": dev, "state": state, "connection": conn}
        elif typ == "ethernet" and eth["device"] is None:
            eth = {"device": dev, "state": state, "connection": conn}
    out["ethernet"] = eth

    # Saved Wi-Fi connections: SSID -> connection name
    saved = {}
    for line in run("nmcli", "-t", "-f", "NAME,TYPE", "connection", "show").splitlines():
        name, typ = (fields(line) + ["", ""])[:2]
        if typ == "802-11-wireless":
            ssid = run("nmcli", "-g", "802-11-wireless.ssid", "connection", "show", "id", name).strip()
            saved[ssid or name] = name

    # Scan results, one entry per SSID (strongest AP wins; the in-use AP always wins)
    nets = {}
    if out["wifiEnabled"]:
        listing = run("nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY,CHAN,FREQ,RATE",
                      "device", "wifi", "list", "--rescan", "no")
        for line in listing.splitlines():
            inuse, ssid, signal, sec, chan, freq, rate = (fields(line) + [""] * 7)[:7]
            if not ssid:
                continue
            entry = {
                "ssid": ssid,
                "signal": int(signal or 0),
                "security": sec.strip() if sec.strip() not in ("", "--") else "",
                "chan": chan,
                "band": "5G" if freq.startswith("5") else ("6G" if freq.startswith("6") else "2.4G"),
                "rate": rate,
                "inUse": inuse.strip() == "*",
                "saved": ssid in saved,
                "connName": saved.get(ssid, ""),
            }
            cur = nets.get(ssid)
            if cur is None or entry["inUse"] or (not cur["inUse"] and entry["signal"] > cur["signal"]):
                nets[ssid] = entry
    networks = sorted(nets.values(), key=lambda n: (not n["inUse"], not n["saved"], -n["signal"]))
    out["networks"] = networks[:14]

    # Active connection details
    active = None
    inuse = next((n for n in networks if n["inUse"]), None)
    dev = wifi_dev["device"] if wifi_dev else None
    if wifi_dev and wifi_dev["state"] == "connected" and inuse:
        info = {}
        for line in run("nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS", "device", "show", dev).splitlines():
            k, _, v = line.partition(":")
            info.setdefault(k.split("[")[0], v)
        active = dict(inuse, device=dev, ip=info.get("IP4.ADDRESS", ""),
                      gateway=info.get("IP4.GATEWAY", ""), dns=info.get("IP4.DNS", ""))
    elif eth["state"] == "connected":
        dev = eth["device"]
        active = {"ssid": eth.get("connection", "Wired"), "wired": True, "device": dev, "signal": 100}
    out["active"] = active
    out["wifiDevice"] = wifi_dev["device"] if wifi_dev else ""

    # Throughput counters for the active device (the dash diffs samples)
    if dev:
        out["rx"] = read_int(f"/sys/class/net/{dev}/statistics/rx_bytes")
        out["tx"] = read_int(f"/sys/class/net/{dev}/statistics/tx_bytes")

    # Tailscale
    ts = {"state": "absent"}
    raw = run("tailscale", "status", "--json", "--peers=false", timeout=3)
    if raw:
        try:
            j = json.loads(raw)
            ips = (j.get("Self") or {}).get("TailscaleIPs") or [""]
            ts = {"state": j.get("BackendState", ""), "ip": ips[0],
                  "host": (j.get("Self") or {}).get("HostName", "")}
        except ValueError:
            pass
    out["tailscale"] = ts

    print(json.dumps(out, ensure_ascii=False))


if __name__ == "__main__":
    main()
