# Task 3 — TrueNAS SCALE VM + iSCSI Storage Integration

Setting up a TrueNAS SCALE virtual machine inside ESXi, creating a ZFS storage pool, configuring iSCSI, and mounting it back as a VMFS datastore on the same ESXi host.

---

## Overview

This task creates a complete software-defined storage loop:

```
ESXi Host
  └── TrueNAS SCALE VM
        ├── ZFS Pool (striped virtual disks)
        ├── iSCSI Target exposed over the network
        └── Mounted back into ESXi as a VMFS datastore
```

---

## Prerequisites

- ESXi 8.0+ host with enough resources (CPU, RAM, disk)
- TrueNAS SCALE ISO uploaded to a datastore
- Network connectivity between ESXi management and the TrueNAS VM NIC
- A second datastore or storage available for the TrueNAS VM files

---

## Part A — Create the TrueNAS VM in ESXi

### VM Configuration

| Setting | Value |
|---|---|
| Name | `TrueNAS-<your-id>` |
| Guest OS Family | Other |
| Guest OS Version | FreeBSD 13 (32-bit) |
| Compatibility | ESXi 8.0 U2 |
| CPUs | 2 vCPUs |
| Memory | 4096 MB |
| Hard Disk 1 | 16 GB (OS disk) |
| Hard Disk 2 | 10 GB (ZFS data disk) |
| Hard Disk 3 | 10 GB (ZFS data disk) |
| Network Adapter | VM Network |
| CD/DVD Drive | Datastore ISO → TrueNAS-SCALE-xx.x.x.iso |

> Add disks 2 and 3 as separate virtual disks — TrueNAS will use them for the ZFS pool (not the OS disk).

### Steps

1. In ESXi Host Client → **Create / Register VM**
2. Select **Create a new virtual machine**
3. Set name and guest OS as above
4. Select your datastore
5. Under **Customize settings**, add 2 extra hard disks (10 GB each)
6. Attach the TrueNAS ISO to the CD/DVD drive
7. Click **Finish** and **Power on**

---

## Part B — Install TrueNAS SCALE

1. Boot the VM — TrueNAS installer loads automatically
2. Follow the on-screen installer (installs to disk 1 / `sda`)
3. After installation, reboot

### Post-install Console Setup

From the TrueNAS console menu:

```
4) Change local administrator password
   → Select: truenas_admin
   → Enter and confirm new password
   → 2FA will be disabled automatically
```

Note the IP shown on the console — this is your TrueNAS web UI address.

Access the web UI:
```
http://<truenas-vm-ip>/ui/signin
Username: admin
Password: <password you set>
```

---

## Part C — Create the ZFS Storage Pool

1. Go to **Storage → Create Pool**
2. Fill in the Pool Creation Wizard:

| Field | Value |
|---|---|
| Pool Name | `<your-pool-name>` |
| Layout | Stripe |
| Disk Size | 10 GB (SSD) |
| Number of VDEVs | 2 |

3. Review summary → **Create Pool**

> ⚠️ STRIPE offers no redundancy. If a disk fails, all data is lost. Use MIRROR or RAIDZ for production.

---

## Part D — Configure iSCSI in TrueNAS

Navigate to **Shares → Block (iSCSI) Shares Targets → Wizard** or configure manually under each tab.

### 1. Create a Portal

**Shares → iSCSI → Portals → Add**

| Field | Value |
|---|---|
| Description | `my-portal` |
| Listen | `0.0.0.0` (all interfaces), Port `3260` |

---

### 2. Create an Initiator Group

**Shares → iSCSI → Initiators → Add**

| Field | Value |
|---|---|
| Description | `my-initiators` |
| Initiators | *(leave blank to allow all)* |

---

### 3. Create an Extent

**Shares → iSCSI → Extents → Add**

| Field | Value |
|---|---|
| Name | `extent` |
| Extent Type | File |
| Path to Extent | `/mnt/<pool-name>/<zvol-name>` |
| Enable TPC | ✅ |
| LUN RPM | SSD |

---

### 4. Create a Target

**Shares → iSCSI → Targets → Add**

| Field | Value |
|---|---|
| Target Name | `my-target` |
| Target Alias | `My-Target` |

Then link the target to the extent:

- Edit the target → **Associated Extents → Add** → select `extent`
- Set Portal Group and Initiator Group

---

### 5. Start iSCSI Service

**System → Services → iSCSI → Start**  
Enable **Start Automatically** to survive reboots.

---

## Part E — Connect ESXi to the iSCSI Target

### 1. Enable Software iSCSI Adapter

In ESXi Host Client:  
**Storage → Adapters → Configure iSCSI**

- Enable iSCSI: **Enabled**
- Note the IQN generated (e.g., `iqn.1998-01.com.vmware:localhost:...`)

### 2. Add Static Target

Under **Static targets → Add static target**:

```
Address: <truenas-vm-ip>
Port:    3260
```

Click **Save configuration** → ESXi will rescan.

### 3. Verify Connectivity (from ESXi shell)

```bash
ping <truenas-vm-ip>
# 3 packets transmitted, 3 received, 0% packet loss
```

### 4. Create a VMFS Datastore on the iSCSI Disk

**Storage → New datastore → Create new VMFS datastore**

| Step | Selection |
|---|---|
| Select device | TrueNAS iSCSI Disk (appears after rescan) |
| Partitioning | Use full disk |
| VMFS Version | 6 |

Click **Finish** — the new datastore appears in the datastore list.

---

## Bonus — Vagrant Provisioning

Automate a companion VM using Vagrant with the VMware Desktop provider.

### Setup

```powershell
mkdir C:\vagrant-lab
cd C:\vagrant-lab
vagrant init
```

### Vagrantfile

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "hashicorp/bionic64"

  config.vm.provider "vmware_desktop" do |v|
    v.vmx["memsize"]   = "2048"
    v.vmx["numvcpus"]  = "2"
  end

  config.vm.network "private_network", ip: "192.168.56.10"
  config.vm.provision "shell", path: "setup.sh"
end
```

### Provisioning Script (`setup.sh`)

```bash
#!/bin/bash

# Show VM IP addresses
echo "=== VM IP Addresses ==="
ip addr show | grep "inet " | grep -v 127.0.0.1

# Create storage mount point
mkdir -p /mnt/lab-storage
echo "=== Storage folder created ==="
ls -la /mnt/
```

### Run

```powershell
vagrant up
```

Vagrant will:
1. Download the base box
2. Boot the VM with VMware Desktop
3. Configure the private network
4. Run `setup.sh` automatically

---

## Notes

- The TrueNAS VM and the ESXi host must be on the same network segment (or have routed connectivity) for iSCSI to work.
- iSCSI traffic should ideally run on a dedicated VMkernel NIC separate from management traffic in production.
- The ZFS pool will show slightly less than raw capacity due to filesystem overhead.
