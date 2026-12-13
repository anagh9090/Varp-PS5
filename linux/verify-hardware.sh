#!/usr/bin/env bash
set -uo pipefail

PASS=0
WARN=0
FAIL=0

pass() { echo "[PASS] $1"; PASS=$((PASS + 1)); }
warn() { echo "[WARN] $1"; WARN=$((WARN + 1)); }
fail() { echo "[FAIL] $1"; FAIL=$((FAIL + 1)); }

# --- 1. RAM Check (target: >= 16 GB; allow >= 15.0 GiB for hardware-reserved RAM) ---
total_kb=$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
total_gib=$(awk -v kb="$total_kb" 'BEGIN {printf "%.2f", kb / 1048576}')
if [ "${total_kb:-0}" -ge 15728640 ]; then
  pass "RAM: ${total_gib} GiB detected (meets >= 16 GB target)"
else
  fail "RAM: ${total_gib} GiB detected (below 16 GB target)"
fi

# --- 2. CPU Check (target: Ryzen 5 5xxx or better; Intel CPUs fail) ---
cpu_model=$(awk -F: '/model name/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null || echo "Unknown CPU")
cpu_cores=$(nproc 2>/dev/null || echo 0)

if [[ "$cpu_model" =~ (Intel|\(R\)[[:space:]]*Core|\(TM\)[[:space:]]*Core|Celeron|Pentium|Xeon) ]]; then
  fail "CPU: $cpu_model (${cpu_cores} threads) — Intel CPU not allowed"
elif [[ "$cpu_model" =~ Ryzen[[:space:]]+([3579])[[:space:]]+([0-9])[0-9]{3} ]]; then
  tier="${BASH_REMATCH[1]}"
  gen="${BASH_REMATCH[2]}"
  if [ "$gen" -gt 5 ] || { [ "$gen" -eq 5 ] && [ "$tier" -ge 5 ]; } || { [ "$gen" -ge 4 ] && [ "$tier" -ge 7 ]; }; then
    pass "CPU: $cpu_model (${cpu_cores} threads) — meets/exceeds Ryzen 5 5xxx tier"
  else
    fail "CPU: $cpu_model (${cpu_cores} threads) — below Ryzen 5 5xxx tier"
  fi
elif [[ "$cpu_model" =~ (EPYC|Threadripper|Ryzen[[:space:]]+AI) ]]; then
  pass "CPU: $cpu_model (${cpu_cores} threads) — workstation/AI tier"
else
  warn "CPU: $cpu_model (${cpu_cores} threads) — unrecognized model string; manual check advised"
fi

# --- 3. GPU & VRAM Check (target: RTX 4070 / >= 12 GB VRAM; integrated graphics fail) ---
vga_info=""
if command -v lspci >/dev/null 2>&1; then
  vga_info=$(lspci | grep -iE 'vga|3d|display' || true)
fi

if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
  gpu_line=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits | head -n1)
  gpu_name=$(echo "$gpu_line" | awk -F',' '{gsub(/^[ \t]+/, "", $1); print $1}')
  vram_mib=$(echo "$gpu_line" | awk -F',' '{gsub(/^[ \t]+/, "", $2); printf "%.0f", $2}')
  vram_gib=$(awk -v mib="${vram_mib:-0}" 'BEGIN {printf "%.2f", mib / 1024}')

  has_vram=0
  has_tier=0
  [ "${vram_mib:-0}" -ge 11500 ] && has_vram=1
  if [[ "$gpu_name" =~ (RTX[[:space:]]*(4070|4080|4090|50[6-9]0)|RTX[[:space:]]*[5-9][0-9]{3}|A[0-9]{2}|L[0-9]{2}|H100|H200|B100|B200) ]]; then
    has_tier=1
  fi

  if [ "$has_tier" -eq 1 ] && [ "$has_vram" -eq 1 ]; then
    pass "GPU: $gpu_name with ${vram_gib} GiB VRAM — meets/exceeds RTX 4070 (12 GB)"
  elif [ "$has_tier" -eq 1 ] && [ "$has_vram" -eq 0 ]; then
    fail "GPU: $gpu_name has only ${vram_gib} GiB VRAM (needs ~12 GB)"
  elif [ "$has_tier" -eq 0 ] && [ "$has_vram" -eq 1 ]; then
    warn "GPU: $gpu_name has ${vram_gib} GiB VRAM, but model tier may be below RTX 4070"
  else
    fail "GPU: $gpu_name (${vram_gib} GiB VRAM) — below RTX 4070 (12 GB) target"
  fi
elif [[ "$vga_info" =~ (Intel.*(Graphics|UHD|Iris)|AMD/ATI.*(Radeon[[:space:]]*(Graphics|Vega)|Lucienne|Rembrandt|Phoenix|Raphael|Strix|Hawk)|Integrated[[:space:]]Graphics) ]]; then
  fail "GPU: Integrated graphics detected (${vga_info}) — dedicated GPU with >= 12 GB VRAM required"
else
  fail "GPU: No qualifying NVIDIA GPU detected (${vga_info:-no display info})"
fi

echo "---"
echo "Summary: $PASS passed, $WARN warnings, $FAIL failed"

if [ "$FAIL" -eq 0 ]; then
  exit 0
else
  exit 1
fi
