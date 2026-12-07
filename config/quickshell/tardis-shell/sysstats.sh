#!/bin/sh
# Lightweight system snapshot for the TARDIS shell bar.
load=$(awk '{print $1, $2, $3}' /proc/loadavg 2>/dev/null)
uptime_s=$(awk '{printf "%d", $1}' /proc/uptime 2>/dev/null)
mem=$(free -k 2>/dev/null | awk '/^Mem:/ {print $2, $3, $6, $7}')
swap=$(free -k 2>/dev/null | awk '/^Swap:/ {print $2, $3}')

{
    printf 'LOAD %s\n' "${load:-0 0 0}"
    printf 'UPTIME %s\n' "${uptime_s:-0}"
    printf 'MEM %s\n' "${mem:-0 0 0 0}"
    printf 'SWAP %s\n' "${swap:-0 0}"
    for h in /sys/class/hwmon/hwmon*; do
        [ -d "$h" ] || continue
        name=$(cat "$h/name" 2>/dev/null) || continue
        for t in "$h"/temp*_input; do
            [ -f "$t" ] || continue
            val=$(cat "$t" 2>/dev/null)
            lab=$(cat "${t%_input}_label" 2>/dev/null)
            [ -n "$val" ] && printf 'TEMP %s|%s|%d\n' "$name" "${lab:-sensor}" "$((val / 1000))"
        done
    done
    ps -eo rss=,comm= --sort=-rss 2>/dev/null | head -n 5 | while read -r rss comm; do
        printf 'PROC %s|%s\n' "$rss" "$comm"
    done
} | awk '
function clean(s) { gsub(/["\\]/, "", s); return s }
$1 == "LOAD"   { l1 = $2; l5 = $3; l15 = $4 }
$1 == "UPTIME" { up = $2 }
$1 == "MEM"    { mt = $2; mu = $3; mc = $4; ma = $5 }
$1 == "SWAP"   { st = $2; su = $3 }
$1 == "TEMP" {
    split($2, p, "|")
    src = p[1]; lab = p[2]; v = p[3] + 0
    if (v <= 0 || v > 150) next
    # The same chip can be exposed twice (e.g. two k10temp hwmon nodes):
    # keep one entry per source+label, with the highest reading.
    key = src "|" lab
    if (!(key in tmax)) order[norder++] = key
    if (v > tmax[key]) tmax[key] = v
}
$1 == "PROC" {
    split($2, p, "|")
    procs = procs (nprocs++ ? "," : "") "{\"name\":\"" clean(p[2]) "\",\"rss\":" (p[1] + 0) "}"
}
END {
    for (i = 0; i < norder; i++) {
        key = order[i]; v = tmax[key]
        split(key, kp, "|"); src = kp[1]; lab = kp[2]
        sensors = sensors (i ? "," : "") "{\"source\":\"" clean(src) "\",\"label\":\"" clean(lab) "\",\"value\":" v "}"
        # Tctl carries a +27C offset on this CPU: it is a limit, not a reading.
        if (src == "k10temp" && lab != "Tctl" && v > cpu) cpu = v
        if (src == "amdgpu" && v > gpu) gpu = v
        if (v > maxall) maxall = v
    }
    if (cpu == 0) cpu = maxall
    if (gpu == 0) gpu = maxall
    pct = (mt > 0) ? int(mu * 100 / mt) : 0
    printf "{\"load\":%s,\"load5\":%s,\"load15\":%s,\"uptime\":%d,\"mem\":%d,\"memUsed\":%d,\"memTotal\":%d,\"memCache\":%d,\"memAvail\":%d,\"swapUsed\":%d,\"swapTotal\":%d,\"cpuTemp\":%d,\"gpuTemp\":%d,\"sensors\":[%s],\"procs\":[%s]}\n", l1 + 0, l5 + 0, l15 + 0, up, pct, mu, mt, mc, ma, su, st, cpu, gpu, sensors, procs
}'
