# 🚀 Venus OS GUI v2 Mod Manager

A modular enhancement manager for **Victron Energy Venus OS GUI v2**.

The Mod Manager allows you to install, remove and manage custom GUI enhancements without permanently modifying your original Venus OS installation.

It automatically:

* Detects Overlay-FS installations
* Creates timestamped backups
* Installs only the selected modifications
* Manages the local GUI enhancements and Remote Console Mods together as one bundle
* Keeps Battery Time Estimator (TTG) as an independent option
* Provides Install All and Remove All for every Mod Manager modification
* Restarts the GUI automatically when required

---

# ✨ Current Modules

## 🔋 Battery Time Estimator

Enhances the standard Venus OS Battery Widget with a live, calculated battery time estimate.

### ✨ Features

* 🔋 **Uses the BMS's own Time to Go (TTG) when available**
* 🧮 **Automatically calculates TTG when the BMS does not provide one**
* ⚡ **Charging → estimates time remaining until 100%**
* 🔻 **Discharging → estimates remaining runtime down to 20% State of Charge**
* 📊 **Uses the battery's live State of Charge (SOC) and current**
* 🔋 **Uses the configured Installed Battery Capacity**
* ⏳ **Final 5 Ah of charging → TTG automatically disappears**
* 🚫 **Missing capacity, installed capacity or current data → TTG remains unavailable rather than displaying an incorrect estimate**
* 🔄 **No extra service or background process required**
* 🖥️ **Displays the result directly through the standard Venus OS Battery Widget**

### ⚙️ How It Works

The module adds the required Time to Go calculation directly to the native Venus OS battery data flow.

It first checks whether the selected BMS or battery service already provides:

`/TimeToGo`

If a value is available, the module **uses the BMS's own TTG unchanged**.

If the BMS does not provide a TTG value, the module automatically calculates one using the existing Venus OS D-Bus battery values for:

* 🔋 Battery Current
* 📊 State of Charge (SOC)
* 🔋 Installed Battery Capacity

### ⚡ Charging

When the battery is charging, the module calculates the estimated time remaining until the battery reaches **100%**.

Once the battery is within the final **5 Ah** of its configured capacity, the TTG value is set to zero so that the standard Venus OS Battery Widget naturally stops displaying the time estimate.

### 🔻 Discharging

When the battery is discharging, the module calculates the estimated remaining runtime until the battery reaches **20% SOC**.

This provides a more practical usable-runtime estimate rather than calculating all the way down to 0%.

### 🚫 Missing Data

If the BMS does not provide TTG and the required battery information is unavailable — such as missing capacity, installed capacity or current — the module does **not** attempt to guess the remaining time.

Instead, TTG remains unavailable and the standard Venus OS GUI treats it as **not reported**.

### 📡 Venus OS D-Bus

The calculated value is provided through:

`/Dc/Battery/TimeToGo`

This allows the standard Venus OS GUI to display the calculated battery time without requiring a separate application, external script or background service.

---

## 🌡️ Live Sensor Status Bar

Adds live environmental information directly into the GUI v2 status bar.

### Features

* ✅ Internal temperature
* ✅ External temperature
* ✅ Fridge temperature
* ✅ Water tank level
* ✅ Hot water temperature
* ✅ Automatic light/dark theme icons
* ✅ Native Venus OS D-Bus integration

The installer automatically installs all required SVG icons into:

```text
/data/custom-icons
```

These icons are automatically removed when the module is uninstalled.

No manual installation is required.

---

## ⚡ AC Widget Enhancements

Adds additional live AC information to the standard GUI widgets.

### Features

* ✅ Live Voltage
* ✅ Live Current
* ✅ Live Frequency
* ✅ Available on AC Input Widget
* ✅ Available on AC Loads Widget
* ✅ Uses native Venus OS D-Bus values

The additional information is displayed directly within the existing Venus OS AC widgets without requiring a separate application.

---

## ☀️ Smaller Solar Widget

Changes the Solar Widget's preferred size behaviour so that it can use the smaller widget footprint available in GUI v2.

By default, the standard Venus OS Solar Widget can request a larger widget size depending on the connected solar equipment and available solar information.

This modification changes the widget's preferred size to:

```qml
VenusOS.OverviewWidget_PreferredSize_Any
```

This allows the Solar Widget to occupy a smaller space when the Overview layout permits it.

### 📐 Why Use This Mod?

This modification is particularly useful on **5" Venus OS displays**, where available Overview screen space is limited.

It is especially recommended when the system includes an **Orion device** alongside solar equipment and the Solar Widget takes priority for available widget space.

On a smaller 5" display, the larger preferred Solar Widget can consume valuable Overview space and leave insufficient room for the enhanced **AC Input Widget**, including its additional Voltage, Current and Frequency information.

Installing the **Smaller Solar Widget** module allows the Overview layout to make better use of the available screen area, helping the enhanced AC information remain visible without unnecessarily sacrificing the Solar Widget.

### 📌 Recommended for

The module is particularly useful when using:

* 🖥️ **5" Venus OS displays**
* ☀️ **Solar equipment**
* ⚡ **Orion devices**
* ⚡ **AC Widget Enhancements**

For larger displays, the module is optional and can be installed if a more compact Solar Widget layout is preferred.

### 🔄 Reversible

The modification is fully managed by the Mod Manager.

Before changing the Solar Widget, the installer creates a timestamped backup:

```text
SolarYieldWidget.qml.bak-solar-YYYYMMDD-HHMMSS
```

Removing the module restores the previous Solar Widget automatically.

---

# 📂 Supported Install Locations

The installer automatically detects the correct GUI location.

Priority order:

### Overlay Filesystem

```text
/data/apps/overlay-fs/data/gui-v2/upper
```

Recommended for persistent modifications.

---

### Standard Venus OS

```text
/opt/victronenergy/gui-v2
```

Used automatically when Overlay-FS is unavailable.

No configuration is required.

---

# 🛠 Installation

SSH into your GX device.

Download the installer:

```bash
wget -O /data/gui-mod-manager.sh https://raw.githubusercontent.com/Sarah-1331/Gui_v2-Mod-Manager/main/install.sh
chmod +x /data/gui-mod-manager.sh
/data/gui-mod-manager.sh
```

---

# 📋 Installer Menu

The installer detects the installed state of each module and presents the following menu:

```text
Installed Mods:

1) Battery Time Estimator (TTG)  ✅ Installed
2) GUI Enhancements              ⚠ Partially Installed (2/5)
   - Smaller Solar Widget
   - AC Input / Output Enhancements
   - Live Sensor Status Bar
   - Remote Console Mods

--------------------------------------
3) Install All
4) Remove All
5) Exit
```

## Menu options

- **Battery Time Estimator (TTG)** — installs or removes TTG independently.
- **GUI Enhancements** — installs or removes the complete GUI bundle, including:
  - Smaller Solar Widget
  - AC Input / Output Enhancements (AC Input and AC Loads widgets)
  - Live Sensor Status Bar
  - Remote Console versions of these enhancements (the matching prebuilt package)
- **Install All** — installs TTG and the complete GUI Enhancements bundle. Already-installed components are skipped.
- **Remove All** — restores TTG, all local GUI enhancements and the original Remote Console package.

The installer continues to run its existing compatibility, file, permission, backup and package-checksum validations. Unsupported Venus OS versions are not modified by the Remote Console installer.

## Overlay-fs removal safeguards

Remove All also removes this Mod Manager's own overlay-fs registrations after restoring the modifications. It does **not** silently uninstall a shared overlay-fs installation.

The existing warning lists other applications using overlay-fs and asks for a separate confirmation before a full overlay-fs uninstall. If that confirmation is declined, the shared overlay-fs installation and its data are preserved.

---
 
# 💾 Automatic Backup System

Before any modification is applied, a timestamped backup is created.

Examples:

```text
dbus_systemcalc.py.bak-ttg-20260720-183000

StatusBar_Landscape.qml.bak-sensors-20260720-183010

AcInputWidget.qml.bak-ac-20260720-183020

AcLoadsWidget.qml.bak-ac-20260720-183025

SolarWidget.qml.bak-solar-20260720-183030
```

Backups are stored alongside the modified files.

Your original GUI files are never modified without first creating a backup.

---

# 🔄 Removing Mods

Battery Time Estimator (TTG) remains independent. The **GUI Enhancements** option manages the three local GUI enhancements and Remote Console Mods together. If any part of that bundle is installed, selecting the option removes the installed parts; if none are installed, it runs the installation checks and installs the supported parts.

Removing modifications will:

* Restore the original files from their backups
* Restore the original Remote Console package when selected
* Remove associated resources, such as the custom sensor SVG icons
* Restart the relevant services when required

**Remove All** performs this restoration for every Mod Manager component, then runs the existing overlay-fs registration removal and warning/confirmation process. A full shared overlay-fs uninstall is never performed without its separate confirmation.

---

# 🔁 Venus OS Updates

After a Venus OS update, modified GUI files may be replaced.

If this happens, simply run:

```text
/data/gui-mod-manager.sh
```

and reinstall the desired modules.

The installer will automatically create new backups before applying any modifications.

---

# 📸 Screenshots

Coming soon.

* 🔋 Battery Time Estimator
* 🌡️ Live Sensor Status Bar
* ⚡ AC Widget Enhancements
* ☀️ Smaller Solar Widget

---
