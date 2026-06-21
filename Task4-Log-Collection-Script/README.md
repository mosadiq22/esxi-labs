# Task 4 — ESXi Log Collection Bash Script

A bash script that collects ESXi system information and consolidates syslog files into a single structured report, designed to run directly on the ESXi host shell.

---

## Overview

The script does two things:

1. **Generates a `General_info` file** containing host metadata: hostname, IP address, uptime, ESXi version, and VMX configuration.
2. **Merges syslog files** (including compressed `.gz` archives) into a single `syslog.all` output file, sorted oldest to newest.

---

## Prerequisites

- SSH access to the ESXi host (root)
- Write access to `/var/run/log/` or a VMFS datastore path

---

## Script

### `bash.sh`

```bash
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
```

---

## Usage

```bash
# Upload the script to the ESXi host via SCP or copy-paste into a file
chmod +x bash.sh
bash bash.sh
```

**Expected terminal output:**
```
Script completed successfully.
```

---

## Output Files

After running, two files are created under `/var/run/log/<NAME_ID>/`:

### `General_info`

```
Hostname:
localhost.localdomain

IP Address:
<host-ip>

Uptime:
17:11:53 up 80:59:18, load average: 0.00, 0.00, 0.00

ESXi Version:
VMware ESXi 8.0.3 build-XXXXXXX

VMX Information:
<contents of /etc/vmware/config>
```

### `syslog.all`

```
====== Source Log Files ======
syslog.0.gz
syslog.1.gz
syslog.2.gz
syslog.3.gz
syslog.4.gz

========================================
Contents of: syslog.0.gz
========================================
<decompressed log content>

========================================
Contents of: syslog.1.gz
========================================
...
```

---

## Verification

After running, confirm the files exist and are populated:

```bash
# Check output directory
ls -lrtha /var/run/log/<NAME_ID>/

# View general info
cat /var/run/log/<NAME_ID>/General_info

# Check syslog merge
wc -l /var/run/log/<NAME_ID>/syslog.all
```

---

## Customization

| Variable | Default | Description |
|---|---|---|
| `NAME_ID` | `lab-host-01` | Subdirectory name for this host's output |
| `BASE_DIR` | `/var/run/log/$NAME_ID` | Root output directory |
| `LOG_DIR` | `/var/log` | Directory to scan for syslog files |
| `tail -5` | last 5 files | How many syslog files to include |

To run on a VMFS datastore instead (survives reboots):

```bash
BASE_DIR="/vmfs/volumes/<datastore-name>/logs/$NAME_ID"
```

---

## Notes

- `/var/run/log/` is in-memory (tmpfs) on ESXi and is cleared on reboot. Use a VMFS path for persistent output.
- The fallback (`*.log *.gz`) catches environments where syslog rotation uses different naming.
- `zcat` handles `.gz` files natively — no need to decompress first.
- ESXi syslog files can be large; adjust `tail -5` to control how many are merged.
