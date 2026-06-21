# Task 1 — VM Management via CLI (vim-cmd)

Managing virtual machines on ESXi directly from the shell using `vim-cmd`, without relying on the GUI.

---

## Overview

`vim-cmd` is a built-in ESXi shell utility that allows full VM lifecycle management through the command line. This task covers creating a dummy VM, listing registered VMs, and controlling power states.

---

## Prerequisites

- SSH access to ESXi host (via PuTTY or any SSH client)
- Root privileges on the ESXi shell

---

## Steps

### 1. Create a Dummy VM

```bash
vim-cmd vmsvc/createdummyvm <vm-name> [datastore-name]
```

**Example:**
```bash
vim-cmd vmsvc/createdummyvm testvm-lab [localhost-esx-install-datastore]
# Returns: 3   ← this is the VMID
```

---

### 2. List All Registered VMs

```bash
vim-cmd vmsvc/getallvms
```

**Sample Output:**
```
Vmid  Name        File                                         Guest OS    Version
3     testvm-lab  [datastore] testvm-lab_2/testvm-lab_2.vmx   otherGuest  vmx-21
```

---

### 3. Power On the VM

```bash
vim-cmd vmsvc/power.on <vmid>
```

**Example:**
```bash
vim-cmd vmsvc/power.on 3
# Output: Powering on VM
```

---

### 4. Verify Power State

```bash
vim-cmd vmsvc/power.getstate <vmid>
```

**Example:**
```bash
vim-cmd vmsvc/power.getstate 3
# Output:
# Retrieved runtime info
# Powered on
```

---

### 5. Power Off the VM

```bash
vim-cmd vmsvc/power.off <vmid>
```

**Example:**
```bash
vim-cmd vmsvc/power.off 3
# Output: Powering off VM
```

---

### 6. Confirm Power Off

```bash
vim-cmd vmsvc/power.getstate 3
# Output:
# Retrieved runtime info
# Powered off
```

---

## Command Reference

| Command | Description |
|---|---|
| `vim-cmd vmsvc/createdummyvm <name> [ds]` | Create a new dummy VM on a datastore |
| `vim-cmd vmsvc/getallvms` | List all registered VMs with details |
| `vim-cmd vmsvc/power.on <vmid>` | Power on a VM by ID |
| `vim-cmd vmsvc/power.off <vmid>` | Hard power off a VM by ID |
| `vim-cmd vmsvc/power.suspend <vmid>` | Suspend a VM |
| `vim-cmd vmsvc/power.getstate <vmid>` | Get current power state |
| `vim-cmd vmsvc/destroy <vmid>` | Delete a VM and its files |

---

## Notes

- The VMID returned by `createdummyvm` is used in all subsequent power commands.
- Dummy VMs have no guest OS installed — they are useful for testing infrastructure and datastore behavior.
- Use `vim-cmd vmsvc/getallvms` any time to look up a forgotten VMID.
