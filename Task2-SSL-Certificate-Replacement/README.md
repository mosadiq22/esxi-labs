# Task 2 — SSL Certificate Replacement on ESXi

Replacing the default self-signed SSL certificate on an ESXi host with a custom-generated one using OpenSSL via the ESXi shell.

---

## Overview

By default, ESXi ships with a self-signed certificate that causes browser warnings. This task walks through generating a new RSA key, creating a Certificate Signing Request (CSR), self-signing it, and applying it to the host — all from the CLI.

---

## Prerequisites

- SSH access to the ESXi host (root)
- OpenSSL available in the ESXi shell (included by default)
- A browser to verify the result

---

## Steps

### 1. Inspect Existing Certificates

```bash
ls /etc/vmware/ssl/
```

**Sample output:**
```
castore.pem   icfilterrp.pem        rui.crt      vasa.crt
client.conf   icfiltervp_castore.pem rui.key     vasa.key
fipsmodule.cnf openssl.cnf          server.conf  vsan_kms_client.crt
```

The key files managed in this task are `rui.key` and `rui.crt`.

---

### 2. Backup the Old Certificate

```bash
mkdir /etc/vmware/ssl/backup
cp /etc/vmware/ssl/rui.key /etc/vmware/ssl/backup/rui.key.bak
cp /etc/vmware/ssl/rui.crt /etc/vmware/ssl/backup/rui.crt.bak
```

**Verify the backup:**
```bash
ls /etc/vmware/ssl/backup/
# rui.crt.bak  rui.key.bak
```

---

### 3. Generate a New Private Key (2048-bit RSA)

```bash
openssl genrsa -out /etc/vmware/ssl/rui.key 2048
```

---

### 4. Generate a Certificate Signing Request (CSR)

Replace `<HOST-IP-OR-HOSTNAME>` with your ESXi host's IP or FQDN:

```bash
openssl req -new \
  -key /etc/vmware/ssl/rui.key \
  -out /etc/vmware/ssl/rui.csr \
  -subj "/CN=<HOST-IP-OR-HOSTNAME>/O=VMware/C=US" \
  -rand /dev/urandom
```

> **Note:** The `-rand /dev/urandom` flag avoids the `RAND_load_file` warning that appears on some ESXi versions. It is not a security concern.

**Verify the CSR was created:**
```bash
ls /etc/vmware/ssl/rui.csr
# /etc/vmware/ssl/rui.csr
```

---

### 5. Self-Sign the Certificate (365 days)

```bash
openssl x509 -req -days 365 \
  -in /etc/vmware/ssl/rui.csr \
  -signkey /etc/vmware/ssl/rui.key \
  -out /etc/vmware/ssl/rui.crt
```

**Expected output:**
```
Certificate request self-signature ok
subject=CN = <HOST-IP-OR-HOSTNAME>, O = VMware, C = US
```

---

### 6. Restart the ESXi hostd Service

```bash
/etc/init.d/hostd restart
```

**Expected output:**
```
hostd stopped.
hostd started.
```

---

### 7. Verify the New Certificate in the Browser

Navigate to:
```
https://<your-esxi-host>/#/host/manage/security/certificates
```

You should see the new certificate details:

| Field | Value |
|---|---|
| Issuer | `C=US, O=VMware, CN=<your-host>` |
| Subject | `C=US, O=VMware, CN=<your-host>` |
| Valid From | Date of generation |
| Valid Until | 365 days later |

---

## Rollback

If something goes wrong, restore from backup:

```bash
cp /etc/vmware/ssl/backup/rui.key.bak /etc/vmware/ssl/rui.key
cp /etc/vmware/ssl/backup/rui.crt.bak /etc/vmware/ssl/rui.crt
/etc/init.d/hostd restart
```

---

## Notes

- This process generates a **self-signed** certificate. Browsers will still show a warning unless you import it into your system's trusted CA store or use a certificate signed by a real CA.
- For production environments, use a CA-signed certificate or ESXi's built-in certificate management via vCenter.
- The backup step is critical — losing `rui.key` and `rui.crt` without a backup requires a full ESXi reinstall to restore SSL.
