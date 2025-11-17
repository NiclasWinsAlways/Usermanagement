#!/usr/bin/env bash

# Øvelse 3 - Bash (Linux)
# - Henter alle aktive (running) systemd-services
# - Finder MainPID for hver service
# - Henter CPU- og hukommelsesforbrug for processen via ps
# - Sorterer resultaterne efter belastning
# - Gemmer output i en logfil i brugerens hjemmemappe

# Første argument er hvor mange linjer vi vil se (Top N), default = 10
TOP=${1:-10}

# Logfil i hjemmemappen med tidsstempel
LOGFILE="$HOME/service_log_$(date +%Y%m%d_%H%M%S).log"

# Udskriv header
printf "%-40s %-8s %-8s %-10s %-20s\n" "Service" "PID" "CPU%" "MemMB" "Command"

# 1. Hent alle aktive running systemd-services
systemctl list-units --type=service --state=running --no-legend \
| awk '{print $1}' | while read -r svc; do
    # 2. Hent MainPID for servicen
    pid=$(systemctl show "$svc" -p MainPID --value)

    # spring over services uden PID
    if [ "$pid" -eq 0 ] 2>/dev/null; then
        continue
    fi

    # 3. Hent CPU og hukommelse (RSS) for processen via ps
    # -o %cpu,rss,comm giver CPU%, memory i KB og kommando-navn
    line=$(ps -p "$pid" -o pid= -o %cpu= -o rss= -o comm= 2>/dev/null)
    if [ -z "$line" ]; then
        continue
    fi

    pid_val=$(echo "$line" | awk '{print $1}')
    cpu_val=$(echo "$line" | awk '{print $2}')
    rss_kb=$(echo "$line" | awk '{print $3}')
    cmd_name=$(echo "$line" | awk '{print $4}')

    # Konverter RSS fra KB til MB
    mem_mb=$(echo "scale=2; $rss_kb/1024" | bc)

    # 4. Print én linje for servicen
    printf "%-40s %-8s %-8s %-10s %-20s\n" "$svc" "$pid_val" "$cpu_val" "$mem_mb" "$cmd_name"
done \
| sort -k3 -nr \
| head -n "$TOP" | tee "$LOGFILE"

echo "Log gemt i: $LOGFILE"
