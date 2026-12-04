# Installing VXLAN on pfSense CE 2.9.2

pfSense CE does not include the FreeBSD `if_vxlan` kernel module or VXLAN configuration menus. This repository provides both.

You can install through the pfSense System Patches web package or manually over SSH.

## Method 1: pfSense System Patches package (web GUI)

The patch modifies the web interface and includes a base64-encoded copy of `if_vxlan.ko`. Applying the patch writes the module to `/boot/modules/`, loads it into the kernel, and configures `/boot/loader.conf.local` for persistence across reboots.

### Step 1: Install System Patches

1. In the pfSense web GUI, go to **System > Package Manager > Available Packages**.
2. Search for `System_Patches`.
3. Click **Install**, then **Confirm**.

### Step 2: Add the VXLAN patch

1. Go to **System > Patches**.
2. Click **Add New Patch**.
3. Enter these settings:
   - **Description:** `VXLAN Support for pfSense CE 2.9.2`
   - **URL/Commit ID:**
     ```
     https://raw.githubusercontent.com/james-martinez/Pfsense-VXLAN/2.9.2/vxlan-2.9.2.patch
     ```
   - **Path Strip Count:** `1`
   - **Base Directory:** `/`
   - **Auto Apply:** Checked
4. Click **Save**.

### Step 3: Fetch and apply

1. Find the new patch in the list.
2. Click **Fetch**.
3. Click **Test** to confirm clean application.
4. Click **Apply**.

The web interface is updated and the kernel module loads immediately.

## Method 2: Manual installation (SSH)

If you prefer applying files directly over SSH:

### Step 1: Copy files to pfSense

Copy the `boot`, `etc`, and `usr` directories to the root filesystem:

```sh
scp -r boot etc usr root@<pfsense-ip>:/
```

### Step 2: Set permissions and load the module

SSH into your pfSense host and run:

```sh
chmod 0555 /boot/modules/if_vxlan.ko
echo 'if_vxlan_load="YES"' >> /boot/loader.conf.local
kldload -n /boot/modules/if_vxlan.ko
```

## Verifying the installation

1. Check that the kernel module is loaded:
   ```sh
   kldstat | grep vxlan
   ```
   The command should print a line showing `if_vxlan.ko`.

2. Open the web GUI:
   - Go to **Interfaces > Assignments**.
   - Click the **VXLAN** tab.
   - Click **Add** to create a tunnel interface.
   - Enter your VNI, Local IP, and Remote IP or Multicast Group.
   - Click **Save** and **Apply Changes**.
   - Return to **Interfaces > Assignments** and assign `vxlan0` to an interface.

## Legacy versions

For pfSense 2.9.0 and 2.9.1, use the `2.9.0` branch; its base files match those
releases and its `vxlan-2.9.0.patch` applies cleanly there:

```
https://github.com/james-martinez/Pfsense-VXLAN/tree/2.9.0
```

For pfSense 2.8.0 and 2.8.1, switch to the `2.8.1` branch for the compatible module and base files:

```
https://github.com/james-martinez/Pfsense-VXLAN/tree/2.8.1
```

## Recovering after a pfSense upgrade

A minor-version upgrade (for example 2.9.0 to 2.9.2) reinstalls the base
packages and **overwrites the PHP files the VXLAN patch modified**, but leaves
your `<vxlans>` configuration in `config.xml` in place. On the next boot
pfSense then sees a configured `vxlan0` that the (now stock) code cannot
create, and it can stop at the console with an interface-assignment mismatch
prompt.

If the box hangs at boot after an upgrade:

1. At the console, remove the VXLAN sections from the config so the system boots:
   ```sh
   cp /cf/conf/config.xml /cf/conf/config.xml.bak.vxlan
   vi /cf/conf/config.xml    # delete the <vxlans>...</vxlans> block and any
                             # <optN> entries whose <if> is vxlan0
   ```
   (Alternatively choose option 15 *Restore recent configuration* from the
   console menu, then edit.)
2. Reboot; the system comes up without VXLAN.
3. In **System > Patches**, delete or disable the old VXLAN patch entry (it
   targets the previous release's files).
4. Add the patch URL for your installed branch (see Quick start in
   [README.md](README.md)), then **Fetch** and **Apply**.
5. Re-create the VXLAN interface under **Interfaces > Assignments > VXLAN**
   (copy values from the saved `config.xml.bak.vxlan` if needed) and assign it
   again.

The kernel module does not need to be rebuilt between 2.9.x releases: all of
2.9.0, 2.9.1, and 2.9.2 are built from FreeBSD `16.0-CURRENT@4bdcff554368`
(`__FreeBSD_version` 1600018), and the `if_vxlan.ko` in this repository loads
on all three.
