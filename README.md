# ESXi Administration Labs

A collection of hands-on ESXi administration tasks covering VM management, SSL certificate replacement, iSCSI storage integration with TrueNAS SCALE, and log collection scripting.

---

## Labs

| # | Task | Description |
|---|---|---|
| 1 | [VM Management via CLI](./Task1-VM-Management-CLI/README.md) | Create, list, and control VMs using `vim-cmd` from the ESXi shell |
| 2 | [SSL Certificate Replacement](./Task2-SSL-Certificate-Replacement/README.md) | Replace the default ESXi self-signed certificate with a custom OpenSSL-generated one |
| 3 | [TrueNAS SCALE + iSCSI](./Task3-TrueNAS-iSCSI/README.md) | Deploy TrueNAS SCALE as a VM, create a ZFS pool, expose it via iSCSI, and mount it as a VMFS datastore |
| 4 | [Log Collection Script](./Task4-Log-Collection-Script/README.md) | Bash script to gather ESXi system info and consolidate syslog files into a structured report |

---

## Environment

| Component | Details |
|---|---|
| Hypervisor | VMware ESXi 8.0 Update 3 |
| Storage | TrueNAS SCALE (VM-based) |
| Protocol | iSCSI (Software Adapter) |
| Shell Access | SSH via PuTTY |
| Scripting | Bash, OpenSSL, vim-cmd, esxcli |
| Automation | Vagrant + VMware Desktop Provider |

---

## Repository Structure

```
esxi-labs/
├── Task1-VM-Management-CLI/
│   └── README.md
├── Task2-SSL-Certificate-Replacement/
│   └── README.md
├── Task3-TrueNAS-iSCSI/
│   └── README.md
├── Task4-Log-Collection-Script/
│   ├── README.md
│   └── bash.sh
└── README.md
```
