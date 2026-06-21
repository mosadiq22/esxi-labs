#!/bin/bash

NAME_ID="lab-host-01"   # Change this to identify your host

# Base output directory
BASE_DIR="/var/run/log/$NAME_ID"
mkdir -p "$BASE_DIR"

# ==============================
# Section 1: General Info
# ==============================
GENERAL_FILE="$BASE_DIR/General_info"

{
  echo "Hostname:"
  hostname
  echo ""

  echo "IP Address:"
  esxcli network ip interface ipv4 get | awk 'NR>2 {print $2}'
  echo ""

  echo "Uptime:"
  uptime
  echo ""

  echo "ESXi Version:"
  vmware -v
  echo ""

  echo "VMX Information:"
  cat /etc/vmware/config
} > "$GENERAL_FILE"

# ==============================
# Section 2: Syslog Aggregation
# ==============================
LOG_DIR="/var/log"
OUTPUT_FILE="$BASE_DIR/syslog.all"

cd "$LOG_DIR" || exit

# Find syslog files sorted by date (oldest first, last 5)
LOG_FILES=$(ls -ltz syslog.* 2>/dev/null | tail -5)

# Fallback: if no syslog.* files found, use any 3 .log/.gz files
if [ -z "$LOG_FILES" ]; then
  LOG_FILES=$(ls -ltz *.log *.gz 2>/dev/null | tail -3)
  OUTPUT_FILE="$BASE_DIR/logs.all"
fi

# Write header
echo "====== Source Log Files ======" > "$OUTPUT_FILE"
for file in $LOG_FILES; do
  echo "$file" >> "$OUTPUT_FILE"
done
echo "" >> "$OUTPUT_FILE"

# Merge log content
for file in $LOG_FILES; do
  echo "========================================" >> "$OUTPUT_FILE"
  echo "Contents of: $file"                       >> "$OUTPUT_FILE"
  echo "========================================" >> "$OUTPUT_FILE"

  if echo "$file" | grep -q "\.gz$"; then
    zcat "$file" >> "$OUTPUT_FILE"
  else
    cat "$file"  >> "$OUTPUT_FILE"
  fi

  echo "" >> "$OUTPUT_FILE"
done

echo "Script completed successfully."
