#!/bin/bash
#
# Venus OS GUI v2 Mod Manager
# GUI Enhancements / Remote Console bundle management
#
# Version 1.24
#

set +e # Continue after individual mod failures.

MOD_VERSION="1.24"

# ============================================================
# Terminal colours
# ============================================================

# Disable ANSI colours when output is redirected or NO_COLOR is set.
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    BLUE='\033[0;34m'
    MAGENTA='\033[0;35m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    RESET='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    MAGENTA=''
    CYAN=''
    BOLD=''
    RESET=''
fi

# Apply consistent semantic colours to installer messages.
echo()
{
    local message="$*"
    local colour="$BLUE"

    case "$message" in
        *"ERROR:"*|*"❌"*|*"SKIPPED"*|*"FAILED"*|*"ATTENTION"*|*"Invalid "*|*"not found:"*) colour="$RED" ;;
        *"WARNING:"*|*"WARNING "*|*"⚠"*|*"cancelled"*) colour="$YELLOW" ;;
        *"✅"*|*"installed"*|*"successfully"*|*"preserved."*|*"removed."*|*"syntax OK"*) colour="$GREEN" ;;
        *"===="*|*"----"*|*"Venus OS GUI v2 Mod Manager"*|*"Installed Mods:"*|*"Installing "*|*"Removing "*|*"What would you like"*|*"Choose ["*|*"Select:"*|*"GUI MOD REMOVAL COMPLETE"*) colour="$CYAN" ;;
        *"1)"*|*"2)"*|*"3)"*|*"4)"*|*"5)"*|*"6)"*|*"7)"*) colour="$MAGENTA" ;;
    esac

    printf '%b%s%b\n' "$colour" "$message" "$RESET"
}

ORIG_GUI="/opt/victronenergy/gui-v2"
SYSTEMCALC_DIR="/opt/victronenergy/dbus-systemcalc-py"
SYSTEMCALC="$SYSTEMCALC_DIR/dbus_systemcalc.py"

OVERLAY_APP="/data/apps/overlay-fs"
OVERLAY_ADD="$OVERLAY_APP/add-app-and-directory.sh"
OVERLAY_ENABLE="$OVERLAY_APP/enable.sh"
OVERLAY_CHECK="$OVERLAY_APP/check-folder.sh"
OVERLAY_REMOVE="$OVERLAY_APP/remove-app.sh"
OVERLAY_UNINSTALL="$OVERLAY_APP/uninstall.sh"
OVERLAY_CONF="$OVERLAY_APP/overlay-fs.conf"

NEED_RESTART=0
NEED_SYSTEMCALC_RESTART=0

# ============================================================
# Custom Status Bar Icons
# ============================================================

ICON_DIR="/data/custom-icons"
ICON_BACKUP_DIR="/data/gui-v2-mod-manager/sensor-icons-original"

write_svg()
{
    cat > "$ICON_DIR/$1" <<EOF
$2
EOF
}

install_sensor_icons()
{
    echo "Installing custom status bar icons..."

    mkdir -p "$ICON_DIR" "$ICON_BACKUP_DIR" || return 1
    local icon
    for icon in temp.svg external.svg snowflake.svg water.svg tempB.svg externalB.svg snowflakeB.svg waterB.svg; do
        if [ -e "$ICON_DIR/$icon" ] && [ ! -e "$ICON_BACKUP_DIR/$icon" ]; then cp -p "$ICON_DIR/$icon" "$ICON_BACKUP_DIR/$icon" || return 1; fi
    done

    # White icons
    write_svg temp.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11L12 3l9 8"/><path d="M5 10v10h14V10"/><path d="M9 21V13h6v8"/></svg>' || return 1

    write_svg external.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18"/><path d="M12 3a15 15 0 0 1 0 18"/><path d="M5 5a15 15 0 0 1 14 14"/></svg>' || return 1

    write_svg snowflake.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(12,12)"><g id="arm"><line x1="0" y1="-10" x2="0" y2="0"/><line x1="-2" y1="-8" x2="0" y2="-10"/><line x1="2" y1="-8" x2="0" y2="-10"/></g><use href="#arm" transform="rotate(60)"/><use href="#arm" transform="rotate(120)"/><use href="#arm" transform="rotate(180)"/><use href="#arm" transform="rotate(240)"/><use href="#arm" transform="rotate(300)"/></g></svg>' || return 1

    write_svg water.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2s-5 5-5 8a5 5 0 1 0 10 0c0-3-5-8-5-8zM12 20a3 3 0 0 1-3-3c0-2 2-5 3-6 1 1 3 4 3 6a3 3 0 0 1-3 3z"/></svg>' || return 1

    # Black icons
    write_svg tempB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11L12 3l9 8"/><path d="M5 10v10h14V10"/><path d="M9 21V13h6v8"/></svg>' || return 1

    write_svg externalB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18"/><path d="M12 3a15 15 0 0 1 0 18"/><path d="M5 5a15 15 0 0 1 14 14"/></svg>' || return 1

    write_svg snowflakeB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(12,12)"><g id="arm"><line x1="0" y1="-10" x2="0" y2="0"/><line x1="-2" y1="-8" x2="0" y2="-10"/><line x1="2" y1="-8" x2="0" y2="-10"/></g><use href="#arm" transform="rotate(60)"/><use href="#arm" transform="rotate(120)"/><use href="#arm" transform="rotate(180)"/><use href="#arm" transform="rotate(240)"/><use href="#arm" transform="rotate(300)"/></g></svg>' || return 1

    write_svg waterB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2s-5 5-5 8a5 5 0 1 0 10 0c0-3-5-8-5-8zM12 20a3 3 0 0 1-3-3c0-2 2-5 3-6 1 1 3 4 3 6a3 3 0 0 1-3 3z"/></svg>' || return 1

    echo "Custom icons installed."
    return 0
}

remove_sensor_icons()
{
    echo "Removing custom status bar icons..."

    local icon failed=0
    for icon in temp.svg external.svg snowflake.svg water.svg tempB.svg externalB.svg snowflakeB.svg waterB.svg; do
        if [ -f "$ICON_BACKUP_DIR/$icon" ]; then
            cp -p "$ICON_BACKUP_DIR/$icon" "$ICON_DIR/$icon" || failed=1
            [ "$failed" -eq 1 ] || rm -f "$ICON_BACKUP_DIR/$icon"
        else
            rm -f "$ICON_DIR/$icon" || failed=1
        fi
    done
    rmdir "$ICON_BACKUP_DIR" 2>/dev/null || true
    rmdir "$ICON_DIR" 2>/dev/null || true
    return "$failed"
}


# ============================================================
# Mandatory overlay-fs installation and verification
REMOTE_OVERLAY_DIR="/var/www/venus"
REMOTE_OVERLAY_APP="gui-v2-mod-manager-remote-console"
REMOTE_MERGED_DIR="/data/apps/overlay-fs/data/venus/merged"
GUI_ROOT="$ORIG_GUI"

# There is deliberately no direct-write fallback.
if [ ! -d "$OVERLAY_APP" ]; then
    echo "overlay-fs is required and is not installed; installing Sarah-1331's fork..."
    for TOOL in wget unzip rsync; do
        command -v "$TOOL" >/dev/null 2>&1 || { echo "ERROR: Required command $TOOL is unavailable."; exit 1; }
    done
    OVERLAY_INSTALL="/tmp/gui-mod-manager-overlay-install.sh"
    OVERLAY_INSTALL_URL="https://raw.githubusercontent.com/Sarah-1331/venus-os_overlay-fs/master/install.sh"
    rm -f "$OVERLAY_INSTALL"
    if ! wget -q -O "$OVERLAY_INSTALL" "$OVERLAY_INSTALL_URL" || [ ! -s "$OVERLAY_INSTALL" ]; then
        rm -f "$OVERLAY_INSTALL"; echo "ERROR: Could not download overlay-fs installer."; exit 1
    fi
    if ! bash "$OVERLAY_INSTALL"; then
        rm -f "$OVERLAY_INSTALL"; echo "ERROR: overlay-fs installation failed."; exit 1
    fi
    rm -f "$OVERLAY_INSTALL"
fi

for REQUIRED in "$OVERLAY_ADD" "$OVERLAY_ENABLE" "$OVERLAY_CHECK" "$OVERLAY_REMOVE" "$OVERLAY_UNINSTALL" "$OVERLAY_CONF"; do
    if [ ! -f "$REQUIRED" ]; then
        echo "ERROR: overlay-fs is incomplete: $REQUIRED"
        echo "Refusing to write to the underlying Venus OS filesystem."; exit 1
    fi
done
for REQUIRED_DIR in "$ORIG_GUI" "$SYSTEMCALC_DIR" "$REMOTE_OVERLAY_DIR"; do
    if [ ! -d "$REQUIRED_DIR" ] || [ -L "$REQUIRED_DIR" ]; then
        echo "ERROR: Required overlay directory is missing or a symlink: $REQUIRED_DIR"; exit 1
    fi
done

# The current overlay-fs helper ignores --no-mount and may mount immediately.
# Run the helper normally, then explicitly enable and verify all three paths.
if ! bash "$OVERLAY_ADD" gui-v2-mod-manager "$ORIG_GUI"; then echo "ERROR: Could not register local GUI overlay."; exit 1; fi
if ! bash "$OVERLAY_ADD" gui-v2-mod-manager-systemcalc "$SYSTEMCALC_DIR"; then echo "ERROR: Could not register systemcalc overlay."; exit 1; fi
if ! bash "$OVERLAY_ADD" "$REMOTE_OVERLAY_APP" "$REMOTE_OVERLAY_DIR"; then echo "ERROR: Could not register Remote Console overlay."; exit 1; fi

echo "Enabling overlay-fs..."
if ! bash "$OVERLAY_ENABLE"; then echo "ERROR: overlay-fs enable script reported failure."; exit 1; fi

overlay_path_is_active()
{
    local dir="$1"
    while [ "$dir" != "/" ]; do
        if bash "$OVERLAY_CHECK" "$dir" >/dev/null 2>&1; then return 0; fi
        dir="$(dirname "$dir")"
    done
    return 1
}
for CHECK_DIR in "$ORIG_GUI" "$SYSTEMCALC_DIR" "$REMOTE_OVERLAY_DIR"; do
    if ! overlay_path_is_active "$CHECK_DIR"; then
        echo "ERROR: No active overlay-fs mount covers $CHECK_DIR"
        echo "Refusing to modify any Venus OS files."; exit 1
    fi
done
echo "Active overlay-fs coverage verified for local GUI, systemcalc and Remote Console."

COMPONENTS="$GUI_ROOT/Victron/VenusOS/components"
WIDGETS="$COMPONENTS/widgets"


STATUSBAR_LANDSCAPE="$COMPONENTS/StatusBar_Landscape.qml"

ACINPUT="$WIDGETS/AcInputWidget.qml"
ACLOADS="$WIDGETS/AcLoadsWidget.qml"
SOLAR="$WIDGETS/SolarYieldWidget.qml"

echo
echo "======================================"
echo " Venus OS GUI v2 Mod Manager"
echo " Version $MOD_VERSION"
echo "======================================"
echo

# ============================================================
# Verify files exist
# ============================================================

for FILE in "$STATUSBAR_LANDSCAPE" "$SYSTEMCALC" "$ACINPUT" "$ACLOADS" "$SOLAR"
do
    if [ ! -f "$FILE" ]; then
        echo "❌ Missing file:"
        echo "$FILE"
        exit 1
    fi
done

echo "✅ GUI files located"







# ============================================================
# Backup function
# ============================================================

backup_file()
{
    local file="$1" name="$2" stamp
    [ -f "$file" ] && [ -r "$file" ] || { echo "ERROR: Backup source is missing or unreadable: $file"; return 1; }
    stamp="$(date +%Y%m%d-%H%M%S)"
    BACKUP="$file.bak-$name-$stamp"
    if [ -e "$BACKUP" ] || ! cp -p "$file" "$BACKUP" || ! cmp -s "$file" "$BACKUP"; then
        rm -f "$BACKUP"; echo "ERROR: Could not create and verify backup for $file"; return 1
    fi
    echo "Backup created: $BACKUP"
    return 0
}


# ============================================================
# Restore latest backup
# ============================================================

restore_file()
{
    local file="$1" name="$2" backup
    backup="$(ls -t "$file.bak-$name-"* 2>/dev/null | head -n 1)"
    if [ -z "$backup" ] || [ ! -f "$backup" ]; then echo "ERROR: No verified backup found for $file"; return 1; fi
    if ! cp -p "$backup" "$file" || ! cmp -s "$backup" "$file"; then echo "ERROR: Restore failed; backup retained at $backup"; return 1; fi
    if ! rm -f "$backup"; then echo "ERROR: Restored $file but could not remove backup $backup"; return 1; fi
    echo "Restored: $file"
    NEED_RESTART=1
    return 0
}



# ============================================================
# Mod detection
# ============================================================

battery_backup_exists()
{
    compgen -G "$SYSTEMCALC.bak-ttg-*" > /dev/null
}

battery_installed()
{
    battery_backup_exists && grep -qF "ttg = self._dbusmonitor.get_value" "$SYSTEMCALC"
}


sensors_backup_exists()
{
    compgen -G "$STATUSBAR_LANDSCAPE.bak-sensors-*" > /dev/null
}

sensors_installed()
{
    sensors_backup_exists && grep -qF "id: liveSensorRow" "$STATUSBAR_LANDSCAPE"
}


ac_input_backup_exists()
{
    compgen -G "$ACINPUT.bak-ac-*" > /dev/null
}

ac_input_installed()
{
    ac_input_backup_exists && grep -qF "id: liveValuesArea" "$ACINPUT"
}


ac_loads_backup_exists()
{
    compgen -G "$ACLOADS.bak-ac-*" > /dev/null
}

ac_loads_installed()
{
    ac_loads_backup_exists && grep -qF "id: contentRoot" "$ACLOADS"
}

solar_backup_exists()
{
    compgen -G "$SOLAR.bak-solar-*" > /dev/null
}

solar_installed()
{
    solar_backup_exists &&
        grep -qF "preferredSize: VenusOS.OverviewWidget_PreferredSize_Any" "$SOLAR" &&
        ! grep -qF "_showPhases || _canShowGraph" "$SOLAR"
}

# Detect one unambiguous VE.Bus service and verify its six L1 AC items.
# GetValue success is sufficient: installation does not require live AC voltage.
VEbus_SERVICE=""
AC_VEBUS_REASON="VE.Bus service detection has not run."

detect_vebus_service()
{
    VEbus_SERVICE=""
    AC_VEBUS_REASON=""

    if ! command -v dbus-send >/dev/null 2>&1; then
        AC_VEBUS_REASON="dbus-send is unavailable; cannot inspect VE.Bus services."
        echo "AC widget detection: $AC_VEBUS_REASON"
        return 1
    fi

    local services candidate item candidate_ok
    local -a valid_services=()

    services="$(dbus-send --system --dest=org.freedesktop.DBus \
        --type=method_call --print-reply \
        /org/freedesktop/DBus org.freedesktop.DBus.ListNames 2>/dev/null |
        sed -n 's/.*string "\(com\.victronenergy\.vebus\.[^"]*\)".*/\1/p' | sort -u)"

    if [ -z "$services" ]; then
        AC_VEBUS_REASON="No com.victronenergy.vebus.* service is registered on D-Bus."
        echo "AC widget detection: $AC_VEBUS_REASON"
        return 1
    fi

    while IFS= read -r candidate; do
        [ -n "$candidate" ] || continue
        candidate_ok=1

        for item in \
            /Ac/ActiveIn/L1/V /Ac/ActiveIn/L1/I /Ac/ActiveIn/L1/F \
            /Ac/Out/L1/V /Ac/Out/L1/I /Ac/Out/L1/F
        do
            if ! dbus-send --system --print-reply --dest="$candidate" \
                "$item" com.victronenergy.BusItem.GetValue >/dev/null 2>&1; then
                candidate_ok=0
                break
            fi
        done

        if [ "$candidate_ok" = "1" ]; then
            valid_services+=("$candidate")
        fi
    done <<EOF
$services
EOF

    if [ "${#valid_services[@]}" -eq 1 ]; then
        VEbus_SERVICE="${valid_services[0]}"
        AC_VEBUS_REASON=""
        echo "VE.Bus service selected: $VEbus_SERVICE"
        echo "AC Input ActiveIn and AC Loads Out L1 paths: verified"
        return 0
    elif [ "${#valid_services[@]}" -gt 1 ]; then
        AC_VEBUS_REASON="Multiple VE.Bus services expose all required AC paths; selection is ambiguous: ${valid_services[*]}"
    else
        AC_VEBUS_REASON="No VE.Bus service exposes all six required AC L1 D-Bus items."
    fi

    echo "AC widget detection: $AC_VEBUS_REASON"
    return 1
}





# Shared structural compatibility check and transformation for AC widgets.
# Pre-flight and installation use this same detector to prevent check/install drift.
ac_widget_transform()
{
    local file="$1" mode="$2" kind="$3" service="$4"
    python3 - "$file" "$mode" "$kind" "$service" <<'PY'
import os, re, sys
path, mode, kind, service = sys.argv[1:5]
try:
    with open(path, encoding="utf-8") as f:
        data = f.read()
except Exception as exc:
    print(f"Unable to read {path}: {exc}")
    sys.exit(1)

def brace_end(source, opening):
    depth = 0
    quote = None
    escaped = line_comment = block_comment = False
    i = opening
    while i < len(source):
        ch = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""
        if line_comment:
            if ch == "\n": line_comment = False
        elif block_comment:
            if ch == "*" and nxt == "/":
                block_comment = False
                i += 1
        elif quote:
            if escaped: escaped = False
            elif ch == "\\": escaped = True
            elif ch == quote: quote = None
        elif ch == "/" and nxt == "/":
            line_comment = True
            i += 1
        elif ch == "/" and nxt == "*":
            block_comment = True
            i += 1
        elif ch in ("'", '"') or ord(ch) == 96:
            quote = ch
        elif ch == "{": depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0: return i
        i += 1
    return -1

def locate(pattern, identity, requirements, label):
    found = []
    for match in re.finditer(pattern, data, re.MULTILINE):
        opening = data.find("{", match.start(), match.end())
        closing = brace_end(data, opening)
        if closing < 0: continue
        body = data[opening + 1:closing]
        if identity(body): found.append((match.start(), opening, closing, body))
    if len(found) != 1:
        raise ValueError(f"Expected exactly one {label}; found {len(found)}")
    start, opening, closing, body = found[0]
    for pattern, description in requirements:
        if not re.search(pattern, body, re.MULTILINE | re.DOTALL):
            raise ValueError(f"{label} missing {description}")
    return start, opening, closing, body

try:
    if kind == "input":
        _, _, closing, _ = locate(
            r"\bLoader\s*\{",
            lambda b: re.search(r"\bid\s*:\s*sideGaugeLoader\b", b)
                      and re.search(r"\bsourceComponent\s*:\s*ThreePhaseBarGauge\s*\{", b),
            [(r"\bactive\s*:\s*root\._showSideGauge\b", "side gauge activation"),
             (r"\bphaseModel\s*:\s*root\.input\.phases\b", "phase model"),
             (r"\binputMode\s*:\s*true\b", "input mode")],
            "AC Input side-gauge Loader")
        if "id: liveValuesArea" in data:
            raise ValueError("live-values block already exists")
        if mode == "check":
            print("AC Input side-gauge structure recognised")
            sys.exit(0)
        if mode != "apply": raise ValueError("Unknown operation")
        live_values = r'''		Item {
			id: liveValuesArea

			width: contentLayout.width
			height: contentLayout.height
			anchors.left: parent.left
			anchors.top: parent.top

			Label {
				id: acLiveLabel
				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
					bottomMargin: Theme.geometry_baseline_spacing
				}
				text: (acVoltage.valid ? acVoltage.value.toFixed(0) + " V" : "--- V") + "  " +
				      (acCurrent.valid ? acCurrent.value.toFixed(1) + " A" : "--.- A") + "  " +
				      (acFrequency.valid ? acFrequency.value.toFixed(1) + " Hz" : "--.- Hz")
				font.pixelSize: 22
				fontSizeMode: Text.Fit
				minimumPixelSize: 10
				horizontalAlignment: Text.AlignHCenter
				elide: Text.ElideNone
				color: Theme.color_font_primary
				visible: acVoltage.valid && acVoltage.value >= 10
				z: 100
			}
		}

		VeQuickItem {
			id: acVoltage
			uid: "__VEBUS_SERVICE__/Ac/ActiveIn/L1/V"
		}
		VeQuickItem {
			id: acCurrent
			uid: "__VEBUS_SERVICE__/Ac/ActiveIn/L1/I"
		}
		VeQuickItem {
			id: acFrequency
			uid: "__VEBUS_SERVICE__/Ac/ActiveIn/L1/F"
		}'''
        updated = data[:closing + 1] + "\n\n" + live_values + data[closing + 1:]

    elif kind == "loads":
        start, opening, closing, body = locate(
            r"\bcontentItem\s*:\s*AcWidgetContent\s*\{",
            lambda b: True,
            [(r"\bwidget\s*:\s*root\b", "widget binding"),
             (r'iconSource\s*:\s*"qrc:/images/acloads\.svg"', "AC Loads icon"),
             (r"\bgaugeValueType\s*:\s*VenusOS\.Gauges_ValueType_RisingPercentage", "gauge type"),
             (r"\bgaugeMaximumValue\s*:\s*[^;\n]+", "gauge maximum")],
            "AC Loads AcWidgetContent")
        if "id: contentRoot" in data:
            raise ValueError("live-values wrapper already exists")
        if mode == "check":
            print("AC Loads AcWidgetContent structure recognised")
            sys.exit(0)
        if mode != "apply": raise ValueError("Unknown operation")
        line_start = data.rfind("\n", 0, start) + 1
        indent = data[line_start:start]
        if indent.strip(): raise ValueError("Unexpected contentItem indentation")
        shifted = "".join(("\t" + line) if line.strip() else line
                          for line in body.splitlines(keepends=True))
        extras = r'''
		VeQuickItem {
			id: acVoltage
			uid: "__VEBUS_SERVICE__/Ac/Out/L1/V"
		}
		VeQuickItem {
			id: acCurrent
			uid: "__VEBUS_SERVICE__/Ac/Out/L1/I"
		}
		VeQuickItem {
			id: acFrequency
			uid: "__VEBUS_SERVICE__/Ac/Out/L1/F"
		}
		Label {
			id: acLiveLabel
			anchors {
				left: parent.left
				right: parent.right
				bottom: parent.bottom
				bottomMargin: Theme.geometry_baseline_spacing
			}
			text: (acVoltage.valid ? acVoltage.value.toFixed(0) + " V" : "--- V") + "  " +
			      (acCurrent.valid ? acCurrent.value.toFixed(1) + " A" : "--.- A") + "  " +
			      (acFrequency.valid ? acFrequency.value.toFixed(1) + " Hz" : "--.- Hz")
			font.pixelSize: 22
			fontSizeMode: Text.Fit
			minimumPixelSize: 10
			horizontalAlignment: Text.AlignHCenter
			elide: Text.ElideNone
			color: Theme.color_font_primary
			visible: acVoltage.valid && acVoltage.value >= 10
			z: 100
		}'''
        replacement = (indent + "contentItem: Item {\n"
            + indent + "\tid: contentRoot\n"
            + indent + "\tanchors.fill: parent\n\n"
            + indent + "\tAcWidgetContent {\n"
            + indent + "\t\tanchors.fill: parent" + shifted
            + indent + "\t}\n" + extras + "\n" + indent + "}")
        updated = data[:line_start] + replacement + data[closing + 1:]
    else:
        raise ValueError("Unknown widget type")

    updated = updated.replace("__VEBUS_SERVICE__", service)
    original_mode = os.stat(path).st_mode
    temp_path = path + ".gui-mod-manager.tmp"
    with open(temp_path, "w", encoding="utf-8") as f:
        f.write(updated)
    os.chmod(temp_path, original_mode)
    os.replace(temp_path, path)
    print(f"AC {kind} enhancement applied")
except Exception as exc:
    print(f"AC {kind.title()} compatibility error: {exc}")
    sys.exit(1)
PY
}

# Read-only pre-flight checks. All mods are checked before Install All makes changes.
preflight_all()
{
    PREFLIGHT_BATTERY=0; PREFLIGHT_SENSORS=0; PREFLIGHT_AC_INPUT=0; PREFLIGHT_AC_LOADS=0; PREFLIGHT_SOLAR=0
    echo
    echo "======================================"
    echo " PRE-FLIGHT - no files changed"
    echo "======================================"

    detect_vebus_service || true

    if [ -f "$SYSTEMCALC" ] && [ -r "$SYSTEMCALC" ] && [ -w "$SYSTEMCALC" ] && grep -Fq "newvalues['/Dc/Battery/TimeToGo'] = self._dbusmonitor.get_value" "$SYSTEMCALC" && ! battery_installed; then
        PREFLIGHT_BATTERY=1; echo "Battery Time Estimator: READY"
    elif battery_installed; then echo "Battery Time Estimator: ALREADY INSTALLED"
    else echo "Battery Time Estimator: SKIPPED - systemcalc target, permissions or insertion point check failed"
    fi

    if [ -f "$STATUSBAR_LANDSCAPE" ] && [ -r "$STATUSBAR_LANDSCAPE" ] && [ -w "$STATUSBAR_LANDSCAPE" ] && grep -Fq "id: clockLabel" "$STATUSBAR_LANDSCAPE" && ! sensors_installed; then
        PREFLIGHT_SENSORS=1; echo "Live Sensor Status Bar: READY"
    elif sensors_installed; then echo "Live Sensor Status Bar: ALREADY INSTALLED"
    else echo "Live Sensor Status Bar: SKIPPED - status bar target, permissions or insertion point check failed"
    fi

    if [ -n "$VEbus_SERVICE" ] && [ -f "$ACINPUT" ] && [ -r "$ACINPUT" ] && [ -w "$ACINPUT" ] && ! ac_input_installed; then
        if ac_widget_transform "$ACINPUT" check input "$VEbus_SERVICE"; then
            PREFLIGHT_AC_INPUT=1
            echo "AC Input Widget: READY - side-gauge structure recognised"
        else
            if [ -z "$VEbus_SERVICE" ]; then
                echo "AC Input Widget: SKIPPED - $AC_VEBUS_REASON"
            else
                echo "AC Input Widget: SKIPPED - supported side-gauge structure not found exactly once in $ACINPUT"
            fi
        fi
    elif ac_input_installed; then echo "AC Input Widget: ALREADY INSTALLED"
    elif [ -z "$VEbus_SERVICE" ]; then echo "AC Input Widget: SKIPPED - $AC_VEBUS_REASON"
    else echo "AC Input Widget: SKIPPED - target missing, unreadable or not writable"
    fi

    if [ -n "$VEbus_SERVICE" ] && [ -f "$ACLOADS" ] && [ -r "$ACLOADS" ] && [ -w "$ACLOADS" ] && ! ac_loads_installed; then
        if ac_widget_transform "$ACLOADS" check loads "$VEbus_SERVICE"; then
            PREFLIGHT_AC_LOADS=1
            echo "AC Loads Widget: READY - AcWidgetContent structure recognised"
        else
            if [ -z "$VEbus_SERVICE" ]; then
                echo "AC Loads Widget: SKIPPED - $AC_VEBUS_REASON"
            else
                echo "AC Loads Widget: SKIPPED - supported AcWidgetContent structure not found exactly once in $ACLOADS"
            fi
        fi
    elif ac_loads_installed; then echo "AC Loads Widget: ALREADY INSTALLED"
    elif [ -z "$VEbus_SERVICE" ]; then echo "AC Loads Widget: SKIPPED - $AC_VEBUS_REASON"
    else echo "AC Loads Widget: SKIPPED - target missing, unreadable or not writable"
    fi

    if [ -f "$SOLAR" ] && [ -r "$SOLAR" ] && [ -w "$SOLAR" ] && grep -Fq "_showPhases || _canShowGraph" "$SOLAR" && ! solar_installed; then
        PREFLIGHT_SOLAR=1; echo "Smaller Solar Widget: READY"
    elif solar_installed; then echo "Smaller Solar Widget: ALREADY INSTALLED"
    else echo "Smaller Solar Widget: SKIPPED - solar target, permissions or insertion point check failed"
    fi
    echo
}

# Print a prominent, actionable report for every mod rejected by pre-flight.
report_preflight_skips()
{
    local skipped=0
    if [ "$PREFLIGHT_BATTERY" != "1" ] && ! battery_installed; then
        skipped=$((skipped + 1))
        echo "SKIPPED: Battery Time Estimator"
        echo "Reason: systemcalc target, permissions or insertion point check failed."
        echo "File: $SYSTEMCALC"
        echo
    fi

    if [ "$PREFLIGHT_SENSORS" != "1" ] && ! sensors_installed; then
        skipped=$((skipped + 1))
        echo "SKIPPED: Live Sensor Status Bar"
        echo "Reason: status bar target, permissions or insertion point check failed."
        echo "File: $STATUSBAR_LANDSCAPE"
        echo
    fi

    if [ "$PREFLIGHT_AC_INPUT" != "1" ] && ! ac_input_installed; then
        skipped=$((skipped + 1))
        echo "SKIPPED: AC Input Widget"
        if [ -z "$VEbus_SERVICE" ]; then
            echo "Reason: $AC_VEBUS_REASON"
        elif [ -f "$ACINPUT" ] && [ -r "$ACINPUT" ] && [ -w "$ACINPUT" ]; then
            echo "Reason: supported side-gauge Loader structure was not found exactly once."
        else
            echo "Reason: target is missing, unreadable or not writable."
        fi
        echo "File: $ACINPUT"
        echo
    fi

    if [ "$PREFLIGHT_AC_LOADS" != "1" ] && ! ac_loads_installed; then
        skipped=$((skipped + 1))
        echo "SKIPPED: AC Loads Widget"
        if [ -z "$VEbus_SERVICE" ]; then
            echo "Reason: $AC_VEBUS_REASON"
        elif [ -f "$ACLOADS" ] && [ -r "$ACLOADS" ] && [ -w "$ACLOADS" ]; then
            echo "Reason: supported AcWidgetContent structure was not found exactly once."
        else
            echo "Reason: target is missing, unreadable or not writable."
        fi
        echo "File: $ACLOADS"
        echo
    fi

    if [ "$PREFLIGHT_SOLAR" != "1" ] && ! solar_installed; then
        skipped=$((skipped + 1))
        echo "SKIPPED: Smaller Solar Widget"
        echo "Reason: solar target, permissions or insertion point check failed."
        echo "File: $SOLAR"
        echo
    fi

    echo
    echo "============================================================"
    if [ "$skipped" -gt 0 ]; then
        echo "ATTENTION - MODS REQUIRE INSPECTION"
        echo "WARNING: $skipped mod(s) were skipped and require inspection."
        echo "No backup was created and no changes were made to those skipped mod files."
    else
        echo "INSTALLATION REPORT"
        echo "No mods were skipped by pre-flight."
    fi
    echo "============================================================"
}

# ============================================================
# Battery Time Estimator
# ============================================================

install_battery()
{
    if battery_installed; then
        echo
        echo "⚠ Battery Time Estimator is already installed."
        echo
        return 1
    fi

    echo
    echo "Installing Battery Time Estimator..."
    echo

    if ! backup_file "$SYSTEMCALC" "ttg"; then return 1; fi

    if ! python3 - "$SYSTEMCALC" <<'PY'
import sys

file = sys.argv[1]

with open(file, "r") as f:
    data = f.read()

old = "\t\t\tnewvalues['/Dc/Battery/TimeToGo'] = self._dbusmonitor.get_value(self._batteryservice,'/TimeToGo')"

new = """\t\t\tttg = self._dbusmonitor.get_value(self._batteryservice, '/TimeToGo')
\t\t\tif ttg is None:
\t\t\t\tcapacity = self._dbusmonitor.get_value(self._batteryservice, '/Capacity')
\t\t\t\tinstalled = self._dbusmonitor.get_value(self._batteryservice, '/InstalledCapacity')
\t\t\t\tcurrent = self._dbusmonitor.get_value(self._batteryservice, '/Dc/0/Current')

\t\t\t\tif capacity is not None and installed is not None and current is not None and abs(current) > 0.1:
\t\t\t\t\tif current < 0:
\t\t\t\t\t\t# Discharging: time until 20%
\t\t\t\t\t\tttg = max(0, (capacity - installed * 0.20) / abs(current) * 3600)
\t\t\t\t\telse:
\t\t\t\t\t\t# Charging: time until 100%
\t\t\t\t\t\tremaining_ah = installed - capacity

\t\t\t\t\t\tif remaining_ah <= 5:
\t\t\t\t\t\t\t# Final 5 Ah: allow TTG to disappear
\t\t\t\t\t\t\tttg = 0
\t\t\t\t\t\telse:
\t\t\t\t\t\t\tttg = max(0, remaining_ah / current * 3600)

\t\t\tnewvalues['/Dc/Battery/TimeToGo'] = ttg"""

if old not in data:
    print("❌ Could not find original TimeToGo line")
    sys.exit(1)

data = data.replace(old, new, 1)

with open(file, "w") as f:
    f.write(data)

print("✅ Battery Time Estimator code installed")
PY

    then
        echo "ERROR: Battery patch failed; restoring original."
        restore_file "$SYSTEMCALC" "ttg" || echo "ERROR: Manual recovery required; backup retained."
        return 1
    fi
    if ! python3 -c "compile(open('$SYSTEMCALC').read(), '$SYSTEMCALC', 'exec')"; then
        echo "ERROR: Systemcalc syntax validation failed; restoring original."
        restore_file "$SYSTEMCALC" "ttg" || echo "ERROR: Manual recovery required; backup retained."
        return 1
    fi
    echo "✅ Systemcalc syntax OK"

    NEED_SYSTEMCALC_RESTART=1
}


remove_battery()
{
    echo
    echo "Removing Battery Time Estimator..."
    echo

    if ! restore_file "$SYSTEMCALC" "ttg"; then return 1; fi
    NEED_SYSTEMCALC_RESTART=1
    return 0
}

# ============================================================
# Live Sensor Status Bar Mod
# ============================================================

install_sensors()
{
    if sensors_installed; then

        echo
        echo "⚠ Sensor mod backup detected!"
        echo "A previous modification exists."
        echo "Restore the original before installing again."
        echo

        return 1
    fi

    echo "Installing Live Sensor Status Bar"

    if ! backup_file "$STATUSBAR_LANDSCAPE" "sensors"; then return 1; fi
    if ! install_sensor_icons; then
        echo "ERROR: Sensor icon installation failed; restoring status bar and icon files."
        restore_file "$STATUSBAR_LANDSCAPE" "sensors"
        remove_sensor_icons
        return 1
    fi
    if ! python3 - "$STATUSBAR_LANDSCAPE" <<'PY'
import sys

file = sys.argv[1]

with open(file, "r") as f:
    data = f.read()

marker = '''\tLabel {
\t\tid: clockLabel
\t\tanchors.centerIn: parent
\t\tfont.pixelSize: Theme.font_size_body2
\t\tvisible: !breadcrumbs.visible
\t\ttext: ClockTime.currentTime
\t}

\tRow {
\t\tid: connectivityRow
'''

if data.count(marker) != 1:
    print(f"❌ Expected exactly one StatusBar_Landscape insertion point; found {data.count(marker)}")
    sys.exit(1)

custom = r'''	Label {
		id: clockLabel
		anchors.centerIn: parent
		font.pixelSize: Theme.font_size_body2
		visible: !breadcrumbs.visible
		text: ClockTime.currentTime
	}

// === Custom Live Sensor Row with Icons (Final) ===

	Row {
		id: liveSensorRow
		spacing: 16
		anchors.verticalCenter: parent.verticalCenter
		anchors.right: clockLabel.left
		anchors.rightMargin: 20
		visible: true
		opacity: !breadcrumbs.visible ? 1 : 0

		Behavior on opacity {
			enabled: Global.animationEnabled
			OpacityAnimator {
				duration: Theme.animation_page_idleOpacity_duration
			}
		}

		VeQuickItem { id: internalTemp; uid: "dbus/com.victronenergy.temperature.adc_builtin_temp_3/Temperature" }
		VeQuickItem { id: externalTemp; uid: "dbus/com.victronenergy.temperature.adc_builtin_temp_2/Temperature" }
		VeQuickItem { id: fridgeTemp; uid: "dbus/com.victronenergy.temperature.adc_builtin_temp_1/Temperature" }
		VeQuickItem { id: hotWaterTemp; uid: "dbus/com.victronenergy.temperature.adc_builtin_temp_0/Temperature" }
		VeQuickItem { id: waterRemaining; uid: "dbus/com.victronenergy.tank.mopeka_df4fd70d0f62/Remaining" }
		VeQuickItem { id: themeMode; uid: "dbus/com.victronenergy.settings/Settings/Gui/ColorScheme" }

		Row {
			spacing: 4

			Image {
				width: 20
				height: 20
				fillMode: Image.PreserveAspectFit
				source: themeMode.value === 1
					? "file:///data/custom-icons/tempB.svg"
					: "file:///data/custom-icons/temp.svg"
			}

			Label {
				text: internalTemp.valid
					? internalTemp.value.toFixed(1) + "°C"
					: "--.-°C"
				font.bold: true
				font.pixelSize: 18
			}
		}

		Row {
			spacing: 4

			Image {
				width: 20
				height: 20
				fillMode: Image.PreserveAspectFit
				source: themeMode.value === 1
					? "file:///data/custom-icons/externalB.svg"
					: "file:///data/custom-icons/external.svg"
			}

			Label {
				text: externalTemp.valid
					? externalTemp.value.toFixed(1) + "°C"
					: "--.-°C"
				font.bold: true
				font.pixelSize: 18
			}
		}

		Row {
			spacing: 4

			Image {
				width: 20
				height: 20
				fillMode: Image.PreserveAspectFit
				source: themeMode.value === 1
					? "file:///data/custom-icons/snowflakeB.svg"
					: "file:///data/custom-icons/snowflake.svg"
			}

			Label {
				text: fridgeTemp.valid
					? fridgeTemp.value.toFixed(1) + "°C"
					: "--.-°C"
				font.bold: true
				font.pixelSize: 18
			}
		}
	}

	Row {
		id: water
		spacing: 4
		anchors.verticalCenter: parent.verticalCenter

		anchors.left: alarmButton.visible && alarmButton.enabled
			? alarmButton.right
			: notificationButton.visible
				? notificationButton.right
				: connectivityRow.right

		anchors.leftMargin: 20

		visible: waterRemaining.valid
		opacity: !breadcrumbs.visible ? 1 : 0

		Behavior on opacity {
			enabled: Global.animationEnabled

			OpacityAnimator {
				duration: Theme.animation_page_idleOpacity_duration
			}
		}

		Row {
			spacing: 4

			Image {
				width: 20
				height: 20
				fillMode: Image.PreserveAspectFit
				source: themeMode.value === 1
					? "file:///data/custom-icons/waterB.svg"
					: "file:///data/custom-icons/water.svg"
			}

			Label {
				text: waterRemaining.valid
					? (waterRemaining.value * 1000).toFixed(0) + "L"
					: ""
				font.bold: true
				font.pixelSize: 18
			}
		}
	}

// === End Custom Live Sensor Row ===

	Row {
		id: connectivityRow
'''

data = data.replace(marker, custom, 1)

with open(file, "w") as f:
    f.write(data)

print("✅ Sensor mod inserted into StatusBar_Landscape.qml")
PY

    then
        echo "ERROR: Sensor QML patch failed; rolling back."
        restore_file "$STATUSBAR_LANDSCAPE" "sensors"
        remove_sensor_icons
        return 1
    fi
    NEED_RESTART=1
    echo "Sensors installed"
    return 0
}




remove_sensors()
{

echo "Removing Live Sensor Status Bar"

if ! restore_file "$STATUSBAR_LANDSCAPE" "sensors"; then return 1; fi
if ! remove_sensor_icons; then return 1; fi
return 0
}
# ============================================================
# AC Widget Enhancements
# ============================================================


install_ac()
{

# AC Input and AC Loads are checked separately; neither blocks the other.


echo "Installing AC Widget Enhancements"



# ----------------------------
# AC Input Widget
# ----------------------------

if ac_input_installed; then

	echo "AC Input mod already installed"

else

    if [ "$PREFLIGHT_AC_INPUT" = "1" ]; then
    if ! backup_file "$ACINPUT" "ac"; then return 1; fi
    if ac_widget_transform "$ACINPUT" apply input "$VEbus_SERVICE"; then
        echo "AC Input installed"
        NEED_RESTART=1
    else
        echo "FAILED: AC Input was not installed; restoring original."
        restore_file "$ACINPUT" "ac" || echo "ERROR: AC Input backup retained for manual recovery."
    fi
    else
        echo "AC Input Widget skipped by pre-flight; no backup or changes made."
    fi
fi


# ============================================================
# AC Loads Widget
# ============================================================

if ac_loads_installed; then

    echo "AC Loads mod already installed"

else

    if [ "$PREFLIGHT_AC_LOADS" = "1" ]; then
    if ! backup_file "$ACLOADS" "ac"; then return 1; fi
    if ac_widget_transform "$ACLOADS" apply loads "$VEbus_SERVICE"; then
        NEED_RESTART=1
        echo "AC Loads installed"
    else
        echo "FAILED: AC Loads was not installed; restoring original."
        restore_file "$ACLOADS" "ac" || echo "ERROR: AC Loads backup retained for manual recovery."
    fi
    else
        echo "AC Loads Widget skipped by pre-flight; no backup or changes made."
    fi
fi
}


# ============================================================
# Solar Widget Size
# ============================================================

install_solar()
{
    if solar_installed; then

        echo
        echo "⚠ Solar Widget Size mod is already installed."
        echo
        return 1

    fi

    echo
    echo "Installing Solar Widget Size mod..."
    echo

    if ! backup_file "$SOLAR" "solar"; then return 1; fi
    if ! python3 - "$SOLAR" <<'PY'
import sys

file = sys.argv[1]

with open(file, "r") as f:
    data = f.read()

old = '''\tpreferredSize: _showPhases || _canShowGraph
\t\t\t? VenusOS.OverviewWidget_PreferredSize_PreferLarge
\t\t\t: VenusOS.OverviewWidget_PreferredSize_Any
'''

new = '''\tpreferredSize: VenusOS.OverviewWidget_PreferredSize_Any
'''

if old not in data:
    print("❌ Could not find original Solar preferredSize block")
    print("❌ File was NOT modified")
    sys.exit(1)

data = data.replace(old, new, 1)

with open(file, "w") as f:
    f.write(data)

print("✅ Solar Widget Size modified")
PY

    then
        echo "ERROR: Solar patch failed; restoring original."
        restore_file "$SOLAR" "solar"
        return 1
    fi
    NEED_RESTART=1
    echo "Solar Widget Size installed"
    return 0
}


remove_solar()
{
    echo
    echo "Removing Solar Widget Size mod..."
    echo

    restore_file "$SOLAR" "solar"
}


# ============================================================
# Remove AC Enhancements
# ============================================================


remove_ac()
{

echo "Removing AC Widget Enhancements"


local failed=0
if ac_input_backup_exists; then restore_file "$ACINPUT" "ac" || failed=1; fi
if ac_loads_backup_exists; then restore_file "$ACLOADS" "ac" || failed=1; fi
[ "$failed" -eq 0 ] || { echo "ERROR: One or more AC widgets could not be restored."; return 1; }
return 0
}
# ============================================================
# Remove this mod's overlay-fs registrations
# ============================================================

remove_overlay_registrations()
{
    if [ ! -d "$OVERLAY_APP" ]; then echo "overlay-fs is not installed - no registrations to remove."; return 0; fi
    if [ ! -f "$OVERLAY_REMOVE" ] || [ ! -f "$OVERLAY_CONF" ]; then
        echo "WARNING: overlay-fs removal helper/config missing; registrations left unchanged."; return 1
    fi
    echo "Removing only this Mod Manager's overlay registrations..."
    GUI_SERVICE=""
    if [ -e /service/gui-v2 ] || [ -L /service/gui-v2 ]; then GUI_SERVICE="/service/gui-v2"
    elif [ -e /service/start-gui ] || [ -L /service/start-gui ]; then GUI_SERVICE="/service/start-gui"; fi
    GUI_STOPPED=0; SYSTEMCALC_STOPPED=0
    REG_REMOVE_FAILED=0

    if grep -Eq '(^|[[:space:],])gui-v2-mod-manager([,[:space:]]|$)' "$OVERLAY_CONF"; then
        if [ -n "$GUI_SERVICE" ]; then svc -d "$GUI_SERVICE"; GUI_STOPPED=1; sleep 3
        else echo "WARNING: GUI service not found; cannot stop before unmount."; fi
        if ! bash "$OVERLAY_REMOVE" gui-v2-mod-manager; then echo "WARNING: Local GUI registration removal failed."; REG_REMOVE_FAILED=1; fi
    else echo "Local GUI overlay registration is already absent."; fi

    if grep -qF "gui-v2-mod-manager-systemcalc" "$OVERLAY_CONF"; then
        if [ -e /service/dbus-systemcalc-py ] || [ -L /service/dbus-systemcalc-py ]; then
            svc -d /service/dbus-systemcalc-py; SYSTEMCALC_STOPPED=1
        else echo "WARNING: systemcalc service not found; cannot stop before unmount."; fi
        if ! bash "$OVERLAY_REMOVE" gui-v2-mod-manager-systemcalc; then echo "WARNING: systemcalc registration removal failed."; REG_REMOVE_FAILED=1; fi
    else echo "Systemcalc overlay registration is already absent."; fi

    if grep -qF "$REMOTE_OVERLAY_APP" "$OVERLAY_CONF"; then
        if [ -e /service/vrmlogger ] || [ -L /service/vrmlogger ]; then svc -d /service/vrmlogger; fi
        if ! bash "$OVERLAY_REMOVE" "$REMOTE_OVERLAY_APP"; then echo "WARNING: Remote Console registration removal failed."; REG_REMOVE_FAILED=1; fi
        if [ -e /service/vrmlogger ] || [ -L /service/vrmlogger ]; then svc -u /service/vrmlogger; fi
    else echo "Remote Console overlay registration is already absent."; fi

    if grep -Eq "gui-v2-mod-manager|gui-v2-mod-manager-systemcalc|gui-v2-mod-manager-remote-console" "$OVERLAY_CONF"; then
        echo "ERROR: One or more Mod Manager overlay registrations remain."
        REG_REMOVE_FAILED=1
    fi
    if [ "$REG_REMOVE_FAILED" -ne 0 ]; then
        echo "ERROR: Registration cleanup is incomplete; shared overlay-fs will not be uninstalled."
        if [ "$GUI_STOPPED" = "1" ]; then svc -u "$GUI_SERVICE"; fi
        if [ "$SYSTEMCALC_STOPPED" = "1" ]; then svc -u /service/dbus-systemcalc-py; fi
        return 1
    fi

    echo
    echo "GUI MOD REMOVAL COMPLETE"
    echo "Only this Mod Manager's three registrations have been removed."
    OTHER_APPS="$(awk '
        /^\// && NF >= 2 {
            count = split($2, names, ",")
            for (i = 1; i <= count; i++) {
                if (names[i] != "" && names[i] != "gui-v2-mod-manager" &&
                    names[i] != "gui-v2-mod-manager-systemcalc" &&
                    names[i] != "gui-v2-mod-manager-remote-console") print names[i]
            }
        }
    ' "$OVERLAY_CONF" | sort -u)"
    if [ -n "$OTHER_APPS" ]; then
        echo "Other applications still registered with overlay-fs:"
        printf '%s\n' "$OTHER_APPS" | while IFS= read -r APP_NAME; do [ -n "$APP_NAME" ] && echo "  - $APP_NAME"; done
        echo "A full uninstall disables their overlays and deletes ALL shared overlay data."
    else echo "No other application registrations were found. Full uninstall deletes all remaining overlay data."; fi

    if [ ! -f "$OVERLAY_UNINSTALL" ]; then
        echo "WARNING: overlay-fs uninstall script missing; shared installation preserved."
    else
        read -r -p "Completely uninstall overlay-fs and delete ALL shared overlay data? [y/N]: " CONFIRM_FULL_REMOVE
        case "$CONFIRM_FULL_REMOVE" in
            y|Y|yes|YES|Yes)
                if [ "$SYSTEMCALC_STOPPED" = "0" ] && { [ -e /service/dbus-systemcalc-py ] || [ -L /service/dbus-systemcalc-py ]; }; then
                    svc -d /service/dbus-systemcalc-py; SYSTEMCALC_STOPPED=1
                fi
                bash "$OVERLAY_UNINSTALL" --yes
                if [ -d "$OVERLAY_APP" ]; then echo "WARNING: overlay-fs directory still exists."
                else echo "overlay-fs and all shared overlay data removed."; fi
                ;;
            *) echo "Full overlay-fs removal cancelled; shared installation/data preserved." ;;
        esac
    fi
    if [ "$GUI_STOPPED" = "1" ]; then svc -u "$GUI_SERVICE"; NEED_RESTART=0; else NEED_RESTART=1; fi
    if [ "$SYSTEMCALC_STOPPED" = "1" ]; then
        svc -u /service/dbus-systemcalc-py; NEED_SYSTEMCALC_RESTART=0
    else NEED_SYSTEMCALC_RESTART=1; fi
}

# ============================================================
# Remote Console all-in-one package (separate from local GUI mods)
# ============================================================

REMOTE_TARGET="/var/www/venus/gui-v2"
REMOTE_STATE="/data/gui-v2-mod-manager/remote-console"
REMOTE_BACKUP="$REMOTE_STATE/original" # Legacy-install recovery only
REMOTE_UPPER_ROOT="/data/apps/overlay-fs/data/venus/upper"
REMOTE_MERGED_DIR="/data/apps/overlay-fs/data/venus/merged"
REMOTE_UPPER_BACKUP="$REMOTE_STATE/upper-original"
REMOTE_UPPER_MANIFEST="$REMOTE_STATE/upper-state.json"
REMOTE_STAGE="$REMOTE_STATE/stage"
REMOTE_ADDED_MANIFEST="$REMOTE_STATE/added-paths.json"
REMOTE_MARKER=".gui-v2-mod-manager-remote-console"

REMOTE_MANIFEST_ROOT=""
REMOTE_CHANNEL_NAME=""
REMOTE_CHANNEL_BRANCH=""

remote_console_version()
{
    local version_file version
    for version_file in /opt/victronenergy/version /etc/venus/version; do
        [ -r "$version_file" ] || continue
        version="$(sed -n 's/.*\(3\.[0-9][0-9]*\).*/\1/p' "$version_file" | head -n 1)"
        if [ -n "$version" ]; then
            printf '%s\n' "$version"
            return 0
        fi
    done
    return 1
}

# Read the repository's version index and per-version manifest. The manifest
# supplies the exact release URL and SHA-256; no firmware versions are
# hard-coded in Mod Manager.
remote_console_package_details()
{
    local version="$1"
    local index_file manifest_file manifest_path encoded_path manifest_url details checksum_file

    index_file="/tmp/gui-v2-remote-console-versions.json"
    manifest_file="/tmp/gui-v2-remote-console-manifest.json"
    rm -f "$index_file" "$manifest_file"

    if ! wget -q -O "$index_file" "$REMOTE_MANIFEST_ROOT/versions.json"; then
        echo "ERROR: Could not retrieve the Remote Console version index." >&2
        return 1
    fi

    manifest_path="$(python3 - "$index_file" "$version" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        index = json.load(stream)
    path = index["versions"].get(sys.argv[2])
    if not isinstance(path, str) or not path or path.startswith("/") or ".." in path.split("/"):
        raise ValueError("No safe manifest path for this Venus OS version")
    print(path)
except Exception as exc:
    print("ERROR: " + str(exc), file=sys.stderr)
    sys.exit(1)
PY
)" || {
        rm -f "$index_file"
        echo "ERROR: Venus OS $version is not listed as supported." >&2
        return 1
    }

    encoded_path="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe="/"))' "$manifest_path")"
    manifest_url="$REMOTE_MANIFEST_ROOT/$encoded_path"
    if ! wget -q -O "$manifest_file" "$manifest_url"; then
        rm -f "$index_file" "$manifest_file"
        echo "ERROR: Could not retrieve the Venus OS $version package manifest." >&2
        return 1
    fi

    details="$(python3 - "$manifest_file" "$version" <<'PY'
import json, re, sys, os
try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        manifest = json.load(stream)
    if manifest.get("product") != "remote-console":
        raise ValueError("Manifest product is not remote-console")
    if manifest.get("firmware_version") != sys.argv[2]:
        raise ValueError("Manifest firmware version does not match the device")
    if manifest.get("status") != "available":
        raise ValueError("A package is not currently available for this Venus OS version")
    package = manifest["package"]
    url = package["url"]
    filename = package["filename"]
    checksum = package.get("sha256", "")
    checksum_url = package.get("sha256_url", "")
    prefix = "https://github.com/Sarah-1331/Gui_v2-Remote-Console/releases/download/"
    if not isinstance(url, str) or not url.startswith(prefix):
        raise ValueError("Package URL is outside the trusted Remote Console releases")
    if not isinstance(filename, str) or filename != os.path.basename(filename) or not filename.endswith(".tar.gz"):
        raise ValueError("Package filename is invalid")
    if checksum_url:
        if not isinstance(checksum_url, str) or not checksum_url.startswith(prefix):
            raise ValueError("Package checksum URL is outside the trusted Remote Console releases")
        if checksum:
            raise ValueError("Manifest must use either a fixed SHA-256 or a checksum URL, not both")
    elif not isinstance(checksum, str) or not re.fullmatch(r"[0-9a-fA-F]{64}", checksum):
        raise ValueError("Package SHA-256 is invalid")
    print(url + "|" + checksum.lower() + "|" + filename + "|" + checksum_url)
except Exception as exc:
    print("ERROR: " + str(exc), file=sys.stderr)
    sys.exit(1)
PY
)" || {
        rm -f "$index_file" "$manifest_file"
        echo "ERROR: Could not validate the Remote Console package manifest." >&2
        return 1
    }

    rm -f "$index_file" "$manifest_file"
    printf '%s\n' "$details"
}

remote_console_installed()
{
    [ -f "$REMOTE_TARGET/$REMOTE_MARKER" ] || [ -f "$REMOTE_UPPER_MANIFEST" ] || [ -d "$REMOTE_BACKUP" ]
}

remote_console_channel()
{
    if remote_console_installed; then
        sed -n 's/^Channel: //p' "$REMOTE_TARGET/$REMOTE_MARKER" | sed -n '1p'
    fi
}

# Firmware-family resolver. Exact-version entries override family entries.
# A firmware absent from compatible_firmware_versions is UNTESTED and remains installable.
remote_console_package_details()
{
    local version="$1" index_file="/tmp/gui-v2-remote-console-versions.json"
    local manifest_file="/tmp/gui-v2-remote-console-manifest.json" manifest_path encoded_path details
    rm -f "$index_file" "$manifest_file"
    wget -q -O "$index_file" "$REMOTE_MANIFEST_ROOT/versions.json" || { echo "ERROR: Could not retrieve firmware index." >&2; return 1; }
    manifest_path="$(python3 - "$index_file" "$version" <<'PY'
import json,sys
try:
 d=json.load(open(sys.argv[1],encoding="utf-8")); v=sys.argv[2]
 major,minor=v.split(".",1); family=major+"."+minor[0]+"x"
 p=d.get("versions",{}).get(v) or d.get("families",{}).get(family)
 if not isinstance(p,str) or not p or p.startswith("/") or ".." in p.split("/"): raise ValueError("No manifest for firmware "+v)
 print(p)
except Exception as e: print("ERROR: "+str(e),file=sys.stderr); sys.exit(1)
PY
)" || { rm -f "$index_file"; echo "ERROR: No package defined for Venus OS $version." >&2; return 1; }
    encoded_path="$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1],safe="/"))' "$manifest_path")"
    wget -q -O "$manifest_file" "$REMOTE_MANIFEST_ROOT/$encoded_path" || { rm -f "$index_file" "$manifest_file"; echo "ERROR: Could not retrieve firmware manifest." >&2; return 1; }
    details="$(python3 - "$manifest_file" "$version" "$manifest_path" <<'PY'
import json,re,sys,os
try:
 m=json.load(open(sys.argv[1],encoding="utf-8")); v=sys.argv[2]; path=sys.argv[3]
 if m.get("product")!="remote-console": raise ValueError("Wrong manifest product")
 major,minor=v.split(".",1); family=major+"."+minor[0]+"x"
 if m.get("firmware_version") and m["firmware_version"]!=v: raise ValueError("Firmware-specific manifest mismatch")
 if m.get("firmware_family") and m["firmware_family"]!=family: raise ValueError("Firmware family mismatch")
 if m.get("status")!="available": raise ValueError("Package unavailable")
 good=m.get("compatible_firmware_versions",[]); bad=m.get("incompatible_firmware_versions",[])
 if not isinstance(good,list) or not all(isinstance(x,str) for x in good): raise ValueError("Invalid compatible list")
 if not isinstance(bad,list) or not all(isinstance(x,str) for x in bad): raise ValueError("Invalid incompatible list")
 if not good and m.get("firmware_version")==v: state="compatible"; good=[v]
 elif v in bad: state="incompatible"
 elif v in good: state="compatible"
 else: state="untested"
 p=m["package"]; url=p["url"]; filename=p["filename"]; checksum=p.get("sha256",""); checksum_url=p.get("sha256_url","")
 prefix="https://github.com/Sarah-1331/Gui_v2-Remote-Console/releases/download/"
 if not isinstance(url,str) or not url.startswith(prefix): raise ValueError("Untrusted package URL")
 if not isinstance(filename,str) or filename!=os.path.basename(filename) or not filename.endswith(".tar.gz"): raise ValueError("Invalid filename")
 if checksum_url:
  if not isinstance(checksum_url,str) or not checksum_url.startswith(prefix) or checksum: raise ValueError("Invalid checksum URL")
 elif not isinstance(checksum,str) or not re.fullmatch(r"[0-9a-fA-F]{64}",checksum): raise ValueError("Invalid SHA-256")
 print("|".join([url,checksum.lower(),filename,checksum_url,state,path,",".join(good),",".join(bad)]))
except Exception as e: print("ERROR: "+str(e),file=sys.stderr); sys.exit(1)
PY
)" || { rm -f "$index_file" "$manifest_file"; echo "ERROR: Could not validate firmware manifest." >&2; return 1; }
    rm -f "$index_file" "$manifest_file"
    printf '%s\n' "$details"
}

# Check the installed package's current manifest against the live firmware on every run.
remote_console_firmware_status()
{
    local version branch manifest_path encoded_path file state
    remote_console_installed || return 0
    version="$(remote_console_version)" || { echo "  Firmware compatibility: UNKNOWN (firmware not detected)"; return 0; }
    [ -f "$REMOTE_TARGET/$REMOTE_MARKER" ] || { echo "  Firmware compatibility: UNKNOWN (legacy install)"; return 0; }
    branch="$(sed -n 's/^Branch: //p' "$REMOTE_TARGET/$REMOTE_MARKER" | sed -n '1p')"
    manifest_path="$(sed -n 's/^Manifest: //p' "$REMOTE_TARGET/$REMOTE_MARKER" | sed -n '1p')"
    if [ -z "$branch" ] || [ -z "$manifest_path" ]; then echo "  Firmware compatibility: UNKNOWN (legacy install; no manifest recorded)"; return 0; fi
    encoded_path="$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1],safe="/"))' "$manifest_path" 2>/dev/null)"
    file="/tmp/gui-v2-remote-console-installed-manifest.json"
    if wget -q -O "$file" "https://raw.githubusercontent.com/Sarah-1331/Gui_v2-Remote-Console/$branch/$encoded_path"; then
        state="$(python3 - "$file" "$version" <<'PY'
import json,sys
try:
 m=json.load(open(sys.argv[1],encoding="utf-8")); v=sys.argv[2]
 if v in m.get("incompatible_firmware_versions",[]): print("INCOMPATIBLE")
 elif v in m.get("compatible_firmware_versions",[]) or m.get("firmware_version")==v: print("COMPATIBLE")
 else: print("UNTESTED")
except Exception: print("UNKNOWN")
PY
)"
        rm -f "$file"
        case "$state" in
          COMPATIBLE) echo "  Firmware compatibility: COMPATIBLE (Venus OS $version)" ;;
          UNTESTED) echo "  Firmware compatibility: UNTESTED (Venus OS $version; overlay retained)" ;;
          INCOMPATIBLE) echo "  Firmware compatibility: INCOMPATIBLE (Venus OS $version; overlay retained)" ;;
          *) echo "  Firmware compatibility: UNKNOWN (manifest check failed)" ;;
        esac
    else
        rm -f "$file"; echo "  Firmware compatibility: UNKNOWN (could not check installed manifest)"
    fi
}

install_remote_console()
{
    local version url checksum archive package_details filename required_file channel_choice checksum_url checksum_file firmware_status manifest_path compatible_versions incompatible_versions
    version="$(remote_console_version)" || { echo "Remote Console package not changed: unsupported Venus OS version."; return 1; }
    if remote_console_installed; then echo "Remote Console Mod is already installed ($(remote_console_channel))."; return 0; fi
    echo
    echo "Choose the Remote Console Mod channel:"
    echo "  1) Stable - Main (approved modifications)"
    echo "  2) Test - Development build (test)"
    read -r -p "Select channel [1/2, default 1]: " channel_choice
    case "$channel_choice" in
        ""|1)
            REMOTE_CHANNEL_NAME="Stable - Main"
            REMOTE_CHANNEL_BRANCH="main"
            ;;
        2)
            REMOTE_CHANNEL_NAME="Test - Development"
            REMOTE_CHANNEL_BRANCH="test"
            ;;
        *)
            echo "Remote Console installation cancelled; no files changed."
            return 1
            ;;
    esac
    REMOTE_MANIFEST_ROOT="https://raw.githubusercontent.com/Sarah-1331/Gui_v2-Remote-Console/$REMOTE_CHANNEL_BRANCH"
    echo "Selected: $REMOTE_CHANNEL_NAME"
    if ! overlay_path_is_active "$REMOTE_OVERLAY_DIR"; then echo "ERROR: Remote Console overlay is not active; refusing to write."; return 1; fi
    if [ ! -d "$REMOTE_TARGET" ] || [ -L "$REMOTE_TARGET" ]; then
        echo "ERROR: Remote Console target is missing or is a symlink: $REMOTE_TARGET"
        return 1
    fi
    if [ -e "$REMOTE_STATE" ]; then echo "ERROR: Previous Remote Console state exists; refusing to overwrite."; return 1; fi
    if [ ! -d "$REMOTE_UPPER_ROOT" ] || [ -L "$REMOTE_UPPER_ROOT" ]; then echo "ERROR: overlay-fs upper directory is missing or unsafe: $REMOTE_UPPER_ROOT"; return 1; fi
    for command_name in wget sha256sum tar gzip python3 sed head cp; do
        command -v "$command_name" >/dev/null 2>&1 || { echo "ERROR: Required command $command_name unavailable."; return 1; }
    done

    package_details="$(remote_console_package_details "$version")" || return 1
    IFS='|' read -r url checksum filename checksum_url firmware_status manifest_path compatible_versions incompatible_versions <<< "$package_details"
    if [ "$firmware_status" = "incompatible" ]; then echo "ERROR: Venus OS $version is confirmed incompatible; installation blocked."; return 1; fi
    if [ "$firmware_status" = "untested" ]; then echo "WARNING: Venus OS $version is UNTESTED. Installation is allowed so you can test it."; fi
    [ -n "$url" ] && [ -n "$filename" ] || { echo "ERROR: Package selection failed."; return 1; }
    if [ -n "$checksum_url" ]; then
        checksum_file="/tmp/remote-console-package.sha256"
        rm -f "$checksum_file"
        if ! wget -q -O "$checksum_file" "$checksum_url"; then
            rm -f "$checksum_file"
            echo "ERROR: Could not retrieve the package checksum."
            return 1
        fi
        checksum="$(awk 'NR == 1 {print $1}' "$checksum_file")"
        rm -f "$checksum_file"
    fi
    case "$checksum" in
        *[!0-9a-fA-F]*|'') echo "ERROR: Package SHA-256 is invalid."; return 1 ;;
    esac
    [ "${#checksum}" -eq 64 ] || { echo "ERROR: Package SHA-256 has an invalid length."; return 1; }

    archive="/tmp/$filename"; rm -f "$archive"; rm -rf "$REMOTE_STAGE"
    mkdir -p "$REMOTE_STAGE" || return 1
    echo "Downloading Remote Console package for Venus OS $version..."
    if ! wget -O "$archive" "$url"; then rm -f "$archive"; rm -rf "$REMOTE_STAGE"; echo "ERROR: Download failed."; return 1; fi
    if [ "$(sha256sum "$archive" | awk '{print $1}')" != "$checksum" ]; then
        rm -f "$archive"; rm -rf "$REMOTE_STAGE"; echo "ERROR: Package checksum mismatch."; return 1
    fi
    if ! gzip -t "$archive"; then rm -f "$archive"; rm -rf "$REMOTE_STAGE"; echo "ERROR: Invalid gzip archive."; return 1; fi

    # Reject absolute/traversal paths and links before extraction.
    if ! python3 - "$archive" "$REMOTE_STAGE" <<'PY'
import pathlib, sys, tarfile
archive, destination = sys.argv[1:3]
try:
    with tarfile.open(archive, "r:gz") as bundle:
        members = bundle.getmembers()
        if not members: raise ValueError("archive is empty")
        safe_members = []
        for member in members:
            # GNU tar commonly includes a harmless top-level "." directory.
            # Accept that directory entry, but do not extract it; all actual
            # package paths still undergo strict traversal/type validation.
            if member.name in (".", "./"):
                if not member.isdir():
                    raise ValueError(f"unsafe root entry type: {member.name}")
                continue

            path = pathlib.PurePosixPath(member.name)
            if path.is_absolute() or not path.parts or any(p in ("", ".", "..") for p in path.parts):
                raise ValueError(f"unsafe path: {member.name}")
            if not (member.isfile() or member.isdir()):
                raise ValueError(f"unsupported entry type: {member.name}")
            safe_members.append(member)

        if not safe_members:
            raise ValueError("archive contains no extractable files")
        bundle.extractall(destination, members=safe_members)
except Exception as exc:
    print(f"Archive validation/extraction failed: {exc}", file=sys.stderr); sys.exit(1)
PY
    then rm -f "$archive"; rm -rf "$REMOTE_STAGE"; echo "ERROR: Safe archive validation failed."; return 1; fi
    rm -f "$archive"

    for required_file in index.html venus-gui-v2.js qtloader.js venus-gui-v2.wasm.gz venus-gui-v2.wasm.sha256; do
        if [ ! -s "$REMOTE_STAGE/$required_file" ]; then rm -rf "$REMOTE_STAGE"; echo "ERROR: Package missing $required_file."; return 1; fi
    done
    if [ ! -d "$REMOTE_STAGE/icons" ] || ! gzip -t "$REMOTE_STAGE/venus-gui-v2.wasm.gz"; then
        rm -rf "$REMOTE_STAGE"; echo "ERROR: Package validation failed."; return 1
    fi

    printf 'Installed by GUI v2 Mod Manager\nVenus OS: %s\nChannel: %s\nBranch: %s\nManifest: %s\nCompatible firmware: %s\nIncompatible firmware: %s\n' "$version" "$REMOTE_CHANNEL_NAME" "$REMOTE_CHANNEL_BRANCH" "$manifest_path" "$compatible_versions" "$incompatible_versions" > "$REMOTE_STAGE/$REMOTE_MARKER"
    # Snapshot only the exact upper-layer paths this package will touch.
    # The lower Venus OS tree is never copied, overwritten or restored.
    mkdir -p "$REMOTE_STATE" "$REMOTE_UPPER_BACKUP" || return 1

    # Reject symlinks and incompatible destination objects before writing
    # through the live /var/www/venus overlay mountpoint.
    if ! python3 - "$REMOTE_STAGE" "$REMOTE_TARGET" <<'PY'
import pathlib, sys
stage, target = map(pathlib.Path, sys.argv[1:3])
try:
    for item in stage.rglob("*"):
        rel = item.relative_to(stage)
        current = target
        for index, part in enumerate(rel.parts):
            current = current / part
            if current.is_symlink():
                raise ValueError(f"destination contains a symlink: {current}")
            if current.exists():
                if index < len(rel.parts)-1 and not current.is_dir():
                    raise ValueError(f"destination parent is not a directory: {current}")
                if index == len(rel.parts)-1:
                    if item.is_dir() and not current.is_dir():
                        raise ValueError(f"directory would replace non-directory: {current}")
                    if item.is_file() and not current.is_file():
                        raise ValueError(f"file would replace non-file: {current}")
except Exception as exc:
    print(f"Unsafe destination: {exc}", file=sys.stderr); sys.exit(1)
PY
    then
        rm -rf "$REMOTE_BACKUP" "$REMOTE_STAGE"
        echo "ERROR: Unsafe existing destination path; no package files copied."
        return 1
    fi

    # Record the pre-install state of every package path in the overlay upperdir.
    # Existing upper files are saved individually; absent paths are removed on uninstall.
    if ! python3 - "$REMOTE_STAGE" "$REMOTE_UPPER_ROOT" "$REMOTE_UPPER_BACKUP" "$REMOTE_UPPER_MANIFEST" <<'PY'
import json, os, pathlib, shutil, stat, sys
stage, upper, backup, output = map(pathlib.Path, sys.argv[1:5])
try:
    entries = {}
    paths = set()
    paths.add(pathlib.PurePosixPath("gui-v2"))
    for item in stage.rglob("*"):
        if item.is_symlink():
            raise ValueError(f"unexpected staged symlink: {item.relative_to(stage)}")
        rel = pathlib.PurePosixPath("gui-v2") / item.relative_to(stage)
        paths.add(rel)
        for parent in rel.parents:
            if str(parent) != ".":
                paths.add(parent)
    for rel in sorted(paths, key=lambda p: (len(p.parts), p.as_posix())):
        staged = stage.joinpath(*rel.parts[1:])
        current = upper / rel
        probe = upper
        for part in rel.parts[:-1]:
            probe = probe / part
            if probe.is_symlink():
                raise ValueError(f"upper-layer parent is a symlink: {rel}")
        if current.is_symlink():
            raise ValueError(f"upper-layer path is a symlink: {rel}")
        if not current.exists():
            before = "absent"
        elif current.is_dir():
            if staged.exists() and not staged.is_dir():
                raise ValueError(f"upper-layer directory conflicts with package file: {rel}")
            before = "directory"
        elif current.is_file():
            if staged.is_dir():
                raise ValueError(f"upper-layer file conflicts with package directory: {rel}")
            before = "file"
            saved = backup / rel
            saved.parent.mkdir(parents=True, exist_ok=True)
            st = current.stat()
            shutil.copy2(current, saved)
            try: os.chown(saved, st.st_uid, st.st_gid)
            except OSError: pass
        else:
            raise ValueError(f"unsupported upper-layer object: {rel}")
        item = {"before": before}
        if staged.is_file():
            import hashlib
            item["installed_sha256"] = hashlib.sha256(staged.read_bytes()).hexdigest()
        entries[rel.as_posix()] = item
    output.write_text(json.dumps({"schema_version": 2, "entries": entries}, indent=2), encoding="utf-8")
except Exception as exc:
    print(f"Could not snapshot overlay upper layer: {exc}", file=sys.stderr)
    sys.exit(1)
PY
    then
        rm -rf "$REMOTE_STATE" "$REMOTE_STAGE"
        echo "ERROR: Could not prepare a safe overlay-layer manifest; no package files copied."
        return 1
    fi

    # Copy only into the active overlay mount. Uninstall reverses these exact
    # upperdir changes, exposing untouched lower-layer Venus OS files again.
    if ! cp -a "$REMOTE_STAGE/." "$REMOTE_TARGET/"; then
        echo "ERROR: Copy failed; removing partial overlay changes..."; remote_console_restore_original force; return 1
    fi
    if ! remote_console_installed; then
        echo "ERROR: Install marker missing; removing partial overlay changes..."; remote_console_restore_original force; return 1
    fi
    rm -rf "$REMOTE_STAGE"
    echo "Remote Console modifications for Venus OS $version installed through overlay-fs."
    if [ -e /service/vrmlogger ]; then svc -t /service/vrmlogger
    else echo "WARNING: /service/vrmlogger not found; reload Remote Console manually."; fi
}

remote_console_restore_original()
{
    # Version 1.23+ installs own only the overlay upper-layer entries they
    # create or replace. Remove/restore those entries without touching lowerdir.
    if [ -f "$REMOTE_UPPER_MANIFEST" ]; then
        # OverlayFS upperdirs must not be edited while mounted. Unmount only
        # this shared /var/www/venus overlay pair; leave its config entry and
        # every other overlay mount/registration intact.
        if ! mountpoint -q "$REMOTE_OVERLAY_DIR" || ! mountpoint -q "$REMOTE_MERGED_DIR"; then
            echo "ERROR: Expected Remote Console overlay mounts are not both active; refusing upper-layer cleanup."
            return 1
        fi
        if [ ! -d "$REMOTE_UPPER_ROOT" ] || [ -L "$REMOTE_UPPER_ROOT" ]; then
            echo "ERROR: Overlay upper directory is missing or unsafe; refusing cleanup."
            return 1
        fi
        if ! umount "$REMOTE_OVERLAY_DIR"; then
            echo "ERROR: Could not unmount the /var/www/venus bind overlay; no files changed."
            return 1
        fi
        if ! umount "$REMOTE_MERGED_DIR"; then
            echo "ERROR: Could not unmount the Remote Console merged overlay; attempting to restore its bind mount."
            bash "$OVERLAY_ENABLE" || echo "WARNING: overlay-fs remount failed; reboot may be required."
            return 1
        fi

        local overlay_cleanup_status=0
        if ! python3 - "$REMOTE_UPPER_ROOT" "$REMOTE_UPPER_BACKUP" "$REMOTE_UPPER_MANIFEST" "${1:-safe}" <<'PY'
import hashlib, json, os, pathlib, shutil, sys
upper, backup, manifest = map(pathlib.Path, sys.argv[1:4])
force = len(sys.argv) > 4 and sys.argv[4] == "force"
try:
    data = json.loads(manifest.read_text(encoding="utf-8"))
    if data.get("schema_version") != 2 or not isinstance(data.get("entries"), dict):
        raise ValueError("unsupported overlay-state manifest")
    entries = data["entries"]
    def safe_path(value):
        rel = pathlib.PurePosixPath(value)
        if rel.is_absolute() or not rel.parts or any(p in ("", ".", "..") for p in rel.parts):
            raise ValueError(f"unsafe recorded path: {value}")
        current = upper
        for part in rel.parts[:-1]:
            current = current / part
            if current.is_symlink():
                raise ValueError(f"symlink parent blocks cleanup: {value}")
        path = upper / rel
        if path.is_symlink():
            raise ValueError(f"symlink blocks cleanup: {value}")
        return path
    # Validate every path before changing anything. Preserve files changed by
    # the user or another application instead of deleting someone else's work.
    resolved = {}
    for value, state in entries.items():
        path = safe_path(value)
        before = state.get("before")
        if before not in ("absent", "directory", "file"):
            raise ValueError(f"invalid prior state for {value}")
        if before == "file":
            saved = backup / pathlib.PurePosixPath(value)
            if not saved.is_file() or saved.is_symlink():
                raise ValueError(f"saved upper-layer original is missing: {value}")
        if path.exists():
            if before == "directory" or (before == "absent" and "installed_sha256" not in state):
                if not path.is_dir():
                    raise ValueError(f"unexpected file at directory path: {value}")
            elif path.is_file():
                expected = state.get("installed_sha256")
                actual = hashlib.sha256(path.read_bytes()).hexdigest()
                already_restored = False
                if before == "file":
                    saved = backup / pathlib.PurePosixPath(value)
                    already_restored = actual == hashlib.sha256(saved.read_bytes()).hexdigest()
                if not force and expected and actual != expected and not already_restored:
                    raise ValueError(f"file changed since installation; preserving it: {value}")
            else:
                raise ValueError(f"unexpected object at {value}")
        resolved[value] = (path, state)
    # Restore/remove files first.
    for value, (path, state) in sorted(resolved.items(), key=lambda pair: pair[0].count("/"), reverse=True):
        before = state["before"]
        if before == "file":
            if path.exists() and path.is_dir():
                raise ValueError(f"cannot restore file over directory: {value}")
            saved = backup / pathlib.PurePosixPath(value)
            if path.is_file() and hashlib.sha256(path.read_bytes()).digest() == hashlib.sha256(saved.read_bytes()).digest():
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            temp = path.with_name(path.name + ".gvm-restore-tmp")
            if temp.exists() or temp.is_symlink():
                raise ValueError(f"restore temporary path already exists: {temp}")
            shutil.copy2(saved, temp)
            try:
                st = saved.stat()
                os.chown(temp, st.st_uid, st.st_gid)
            except OSError:
                pass
            os.replace(temp, path)
        elif before == "absent" and path.is_file():
            path.unlink()
    # Remove only directories that did not exist before and are now empty.
    for value, (path, state) in sorted(resolved.items(), key=lambda pair: pair[0].count("/"), reverse=True):
        if state["before"] == "absent" and path.is_dir():
            try: path.rmdir()
            except OSError: pass
        elif state["before"] == "directory" and not path.exists():
            path.mkdir(parents=True, exist_ok=True)
except Exception as exc:
    print(f"Overlay cleanup stopped safely: {exc}", file=sys.stderr)
    sys.exit(1)
PY
        then
            overlay_cleanup_status=1
        fi

        # Rebuild the configured overlays (including other apps' registrations)
        # before returning, even when cleanup detected a conflict.
        if ! bash "$OVERLAY_ENABLE"; then
            echo "ERROR: Could not re-enable overlay-fs after Remote Console cleanup."
            echo "Recovery data retained at $REMOTE_STATE; reboot may be required."
            return 1
        fi
        if ! mountpoint -q "$REMOTE_OVERLAY_DIR" || ! mountpoint -q "$REMOTE_MERGED_DIR"; then
            echo "ERROR: Remote Console overlay did not remount correctly; recovery data retained."
            return 1
        fi
        if [ "$overlay_cleanup_status" -ne 0 ]; then
            echo "ERROR: Overlay cleanup was incomplete; state and backups retained."
            return 1
        fi
        rm -rf "$REMOTE_STATE"
        return 0
    fi

    # Legacy v1.22 and earlier installs have no trustworthy record of which
    # upperdir entries pre-dated the package. Keep their conservative restore.
    [ -d "$REMOTE_BACKUP" ] || { echo "ERROR: No recognised Remote Console install state or legacy backup exists."; return 1; }
    if [ -f "$REMOTE_ADDED_MANIFEST" ]; then
        if ! python3 - "$REMOTE_TARGET" "$REMOTE_ADDED_MANIFEST" "${1:-safe}" <<'PY'
import hashlib, json, pathlib, sys
root = pathlib.Path(sys.argv[1]).resolve()
try:
    data = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8"))
    def safe(value):
        rel = pathlib.PurePosixPath(value)
        if rel.is_absolute() or not rel.parts or any(p in ("", ".", "..") for p in rel.parts):
            raise ValueError(f"unsafe recorded path: {value}")
        current = root
        for part in rel.parts[:-1]:
            current = current / part
            if current.is_symlink():
                raise ValueError(f"symlink parent blocks safe removal: {value}")
        return current / rel.parts[-1]
    for value, expected in sorted(data.get("files", {}).items(), reverse=True):
        path = safe(value)
        if path.is_symlink():
            continue
        elif path.is_file() and ((len(sys.argv) > 3 and sys.argv[3] == "force") or hashlib.sha256(path.read_bytes()).hexdigest() == expected):
            path.unlink()
    for value in sorted(data.get("directories", []), key=lambda x: x.count("/"), reverse=True):
        path = safe(value)
        if path.is_dir() and not path.is_symlink():
            try: path.rmdir()
            except OSError: pass
except Exception as exc:
    print(f"Could not remove package-added paths: {exc}", file=sys.stderr); sys.exit(1)
PY
        then echo "ERROR: Could not safely remove package-added paths; backup preserved."; return 1; fi
    else
        echo "WARNING: Legacy install has no added-path manifest; restoring originals without deleting untracked files."
        rm -f "$REMOTE_TARGET/$REMOTE_MARKER"
    fi
    if ! cp -a "$REMOTE_BACKUP/." "$REMOTE_TARGET/"; then echo "ERROR: Legacy restore failed; backup preserved."; return 1; fi

    # Legacy installs copied the full merged directory back into the overlay.
    # Once the bind and merged mounts are safely down, prune only upper-layer
    # files/directories that are byte-for-byte and metadata-identical to lowerdir.
    if ! mountpoint -q "$REMOTE_OVERLAY_DIR" || ! mountpoint -q "$REMOTE_MERGED_DIR"; then
        echo "ERROR: Expected Remote Console overlay mounts are not both active; legacy backup retained."
        return 1
    fi
    if [ ! -d "$REMOTE_UPPER_ROOT" ] || [ -L "$REMOTE_UPPER_ROOT" ]; then
        echo "ERROR: Overlay upper directory is missing or unsafe; legacy backup retained."
        return 1
    fi
    if ! umount "$REMOTE_OVERLAY_DIR"; then
        echo "ERROR: Could not unmount /var/www/venus; legacy backup retained."
        return 1
    fi
    if ! umount "$REMOTE_MERGED_DIR"; then
        echo "ERROR: Could not unmount merged Remote Console overlay; restoring bind mount."
        bash "$OVERLAY_ENABLE" || echo "WARNING: overlay-fs remount failed; reboot may be required."
        return 1
    fi

    local legacy_prune_status=0
    if ! python3 - "$REMOTE_UPPER_ROOT/gui-v2" "$REMOTE_TARGET" <<'PY'
import hashlib, os, pathlib, stat, sys
upper, lower = map(pathlib.Path, sys.argv[1:3])
def attrs(path):
    try:
        names = sorted(os.listxattr(path, follow_symlinks=False))
        return [(name, os.getxattr(path, name, follow_symlinks=False)) for name in names]
    except (AttributeError, OSError):
        return None
def metadata_equal(a, b, directory=False):
    sa, sb = a.stat(), b.stat()
    fields = (stat.S_IMODE(sa.st_mode), sa.st_uid, sa.st_gid, sa.st_mtime_ns)
    other = (stat.S_IMODE(sb.st_mode), sb.st_uid, sb.st_gid, sb.st_mtime_ns)
    xattrs_a, xattrs_b = attrs(a), attrs(b)
    return fields == other and xattrs_a is not None and xattrs_a == xattrs_b
try:
    if not upper.exists():
        raise ValueError("legacy upper gui-v2 directory is missing")
    dirs_equal = set()
    candidates = [upper] + list(upper.rglob("*"))
    for path in candidates:
        if path.is_symlink():
            continue
        rel = path.relative_to(upper)
        original = lower / rel
        if path.is_dir() and original.is_dir() and not original.is_symlink():
            if metadata_equal(path, original, directory=True):
                dirs_equal.add(path)
    # Remove only regular files whose content and metadata match lowerdir.
    for path in sorted(candidates, key=lambda p: len(p.parts), reverse=True):
        if path.is_symlink() or not path.is_file():
            continue
        original = lower / path.relative_to(upper)
        if not original.is_file() or original.is_symlink():
            continue
        def digest(p):
            h = hashlib.sha256()
            with p.open("rb") as stream:
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    h.update(chunk)
            return h.digest()
        if digest(path) == digest(original) and metadata_equal(path, original):
            path.unlink()
    # Directories are removed deepest-first only if they matched lowerdir
    # before child cleanup and are now empty.
    for path in sorted(dirs_equal, key=lambda p: len(p.parts), reverse=True):
        try: path.rmdir()
        except OSError: pass
except Exception as exc:
    print(f"Legacy upper-layer pruning stopped safely: {exc}", file=sys.stderr)
    sys.exit(1)
PY
    then
        legacy_prune_status=1
    fi

    if ! bash "$OVERLAY_ENABLE"; then
        echo "ERROR: Could not re-enable overlay-fs after legacy cleanup; recovery backup retained."
        return 1
    fi
    if ! mountpoint -q "$REMOTE_OVERLAY_DIR" || ! mountpoint -q "$REMOTE_MERGED_DIR"; then
        echo "ERROR: Remote Console overlay did not remount after legacy cleanup; recovery backup retained."
        return 1
    fi
    if [ "$legacy_prune_status" -ne 0 ]; then
        echo "ERROR: Legacy upper-layer pruning was incomplete; recovery backup retained."
        return 1
    fi
    rm -rf "$REMOTE_BACKUP" "$REMOTE_STAGE" "$REMOTE_ADDED_MANIFEST" "$REMOTE_STATE"
    return 0
}

remote_console_backup_exists()
{
    { [ -f "$REMOTE_UPPER_MANIFEST" ] && [ -d "$REMOTE_UPPER_BACKUP" ]; } || { [ -d "$REMOTE_BACKUP" ] && [ -f "$REMOTE_ADDED_MANIFEST" ]; }
}

remove_remote_console()
{
    if ! remote_console_installed && [ ! -f "$REMOTE_UPPER_MANIFEST" ] && [ ! -d "$REMOTE_BACKUP" ]; then echo "Remote Console modifications are not installed."; return 0; fi
    if ! overlay_path_is_active "$REMOTE_OVERLAY_DIR"; then
        echo "ERROR: Remote Console overlay is not active; refusing to restore through an unverified path."; return 1
    fi
    if [ ! -d "$REMOTE_TARGET" ] || [ -L "$REMOTE_TARGET" ]; then
        echo "ERROR: Remote Console target is missing or is a symlink: $REMOTE_TARGET"
        return 1
    fi
    if ! remote_console_restore_original; then echo "ERROR: Remote Console overlay cleanup failed; recovery data has been retained."; return 1; fi
    echo "Remote Console overlay files removed; underlying Venus OS files are visible again."
    if [ -e /service/vrmlogger ]; then svc -t /service/vrmlogger
    else echo "WARNING: /service/vrmlogger not found; reload Remote Console manually."; fi
}

toggle_remote_console()
{
    if remote_console_installed; then
        remove_remote_console
    else
        install_remote_console
    fi
}

# ============================================================
# Install All result summary
# ============================================================

report_install_all_summary()
{
    local label check_fn initial preflight state

    report_one_install_result()
    {
        label="$1"
        check_fn="$2"
        initial="$3"
        preflight="$4"

        if "$check_fn"; then
            if [ "$initial" = "1" ]; then
                state="Already installed"
            else
                state="Installed"
            fi
        elif [ "$preflight" = "1" ]; then
            state="FAILED"
        else
            state="Skipped / not compatible"
        fi

        printf "  %-29s %s\n" "$label" "$state"
    }

    echo
    echo "======================================"
    echo " INSTALL ALL SUMMARY"
    echo "======================================"

    report_one_install_result "Battery Time Estimator" battery_installed "$INITIAL_BATTERY" "$PREFLIGHT_BATTERY"
    report_one_install_result "Smaller Solar Widget" solar_installed "$INITIAL_SOLAR" "$PREFLIGHT_SOLAR"
    report_one_install_result "AC Input Enhancements" ac_input_installed "$INITIAL_AC_INPUT" "$PREFLIGHT_AC_INPUT"
    report_one_install_result "AC Loads Enhancements" ac_loads_installed "$INITIAL_AC_LOADS" "$PREFLIGHT_AC_LOADS"
    report_one_install_result "Live Sensor Status Bar" sensors_installed "$INITIAL_SENSORS" "$PREFLIGHT_SENSORS"
    report_one_install_result "Remote Console Enhancements" remote_console_installed "$INITIAL_REMOTE" "1"

    echo "======================================"
    echo
}

# ============================================================
# Status Display
# ============================================================


echo "Installed Mods:"
remote_console_firmware_status
echo

if battery_installed; then
    echo "1) Battery Time Estimator (TTG)  ✅ Installed"
else
    echo "1) Battery Time Estimator (TTG)  ❌ Not Installed"
fi

# Local touchscreen GUI enhancements and Remote Console are separate mods.
GUI_ENHANCEMENTS_COUNT=0
sensors_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
ac_input_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
ac_loads_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
solar_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))

if [ "$GUI_ENHANCEMENTS_COUNT" -eq 4 ]; then
    echo "2) GUI Enhancements              ✅ Installed"
elif [ "$GUI_ENHANCEMENTS_COUNT" -gt 0 ]; then
    echo "2) GUI Enhancements              ⚠ Partially Installed ($GUI_ENHANCEMENTS_COUNT/4)"
else
    echo "2) GUI Enhancements              ❌ Not Installed"
fi
echo "   - Smaller Solar Widget"
echo "   - AC Input / Output Enhancements"
echo "   - Live Sensor Status Bar"

if remote_console_installed; then
    REMOTE_INSTALLED_CHANNEL="$(remote_console_channel)"
    echo "3) Remote Console Mod            ✅ Installed ($REMOTE_INSTALLED_CHANNEL)"
else
    echo "3) Remote Console Mod            ❌ Not Installed"
fi

echo
echo "--------------------------------------"
echo "4) Install All"
echo "5) Remove All"
echo "6) Exit"
echo

read -r -p "$(printf '%b' "${CYAN}${BOLD}Select an option: ${RESET}")" OPTION

case "$OPTION" in
1)
    if battery_backup_exists; then
        remove_battery
    else
        preflight_all
        if [ "$PREFLIGHT_BATTERY" = "1" ]; then install_battery
        else echo "ERROR: Battery Time Estimator failed pre-flight; no files changed."; fi
    fi
;;

2)
    if [ "$GUI_ENHANCEMENTS_COUNT" -gt 0 ] || sensors_backup_exists || ac_input_backup_exists || ac_loads_backup_exists || solar_backup_exists; then
        echo
        echo "Removing installed GUI Enhancements..."
        if sensors_backup_exists; then remove_sensors || echo "ERROR: Sensor restoration failed; overlay retained."; fi
        if ac_input_backup_exists || ac_loads_backup_exists; then remove_ac || echo "ERROR: AC widget restoration failed; overlay retained."; fi
        if solar_backup_exists; then remove_solar || echo "ERROR: Solar widget restoration failed; overlay retained."; fi
        echo
        echo "GUI Enhancements removal pass complete."
    else
        preflight_all
        echo "Installing local GUI Enhancements..."
        if [ "$PREFLIGHT_SENSORS" = "1" ]; then install_sensors; fi
        if [ "$PREFLIGHT_AC_INPUT" = "1" ] || [ "$PREFLIGHT_AC_LOADS" = "1" ]; then install_ac; fi
        if [ "$PREFLIGHT_SOLAR" = "1" ]; then install_solar; fi
        echo
        echo "GUI Enhancements installation pass complete."
        report_preflight_skips
    fi
;;

3)
    toggle_remote_console
;;

4)
    # Record the starting state so the final summary distinguishes newly
    # installed components from components that were already present.
    INITIAL_BATTERY=0; battery_installed && INITIAL_BATTERY=1
    INITIAL_SENSORS=0; sensors_installed && INITIAL_SENSORS=1
    INITIAL_AC_INPUT=0; ac_input_installed && INITIAL_AC_INPUT=1
    INITIAL_AC_LOADS=0; ac_loads_installed && INITIAL_AC_LOADS=1
    INITIAL_SOLAR=0; solar_installed && INITIAL_SOLAR=1
    INITIAL_REMOTE=0; remote_console_installed && INITIAL_REMOTE=1

    preflight_all
    echo "Installing all supported mods and packages..."
    if [ "$PREFLIGHT_BATTERY" = "1" ]; then install_battery; fi
    if [ "$PREFLIGHT_SENSORS" = "1" ]; then install_sensors; fi
    if [ "$PREFLIGHT_AC_INPUT" = "1" ] || [ "$PREFLIGHT_AC_LOADS" = "1" ]; then install_ac; fi
    if [ "$PREFLIGHT_SOLAR" = "1" ]; then install_solar; fi
    if ! remote_console_installed; then
        install_remote_console
    else
        echo "Remote Console Mods already installed - skipping."
    fi
    report_preflight_skips
    report_install_all_summary
    echo "Install All pass complete."
;;

5)
    echo
    echo "Removing all Mod Manager modifications..."
    echo
    REMOVE_FAILED=0
    if battery_backup_exists; then remove_battery || REMOVE_FAILED=1; else echo "Battery Time Estimator not installed - skipping"; fi
    if sensors_backup_exists; then remove_sensors || REMOVE_FAILED=1; else echo "Live Sensor Status Bar not installed - skipping"; fi
    if ac_input_backup_exists || ac_loads_backup_exists; then remove_ac || REMOVE_FAILED=1; else echo "AC Widget Enhancements not installed - skipping"; fi
    if solar_backup_exists; then remove_solar || REMOVE_FAILED=1; else echo "Smaller Solar Widget not installed - skipping"; fi
    if remote_console_installed || [ -d "$REMOTE_BACKUP" ]; then remove_remote_console || REMOVE_FAILED=1; else echo "Remote Console Mods not installed - skipping"; fi
    if [ "$REMOVE_FAILED" -ne 0 ]; then
        echo "ERROR: A component could not be restored; overlay registrations are retained."
    else
        remove_overlay_registrations || echo "ERROR: Overlay registration cleanup was incomplete."
    fi
;;

6)
    echo "Exit"
    exit 0
;;

*)
    echo "Invalid option"
;;
esac



# ============================================================
# Restart GUI once
# ============================================================


if [ "$NEED_SYSTEMCALC_RESTART" = "1" ]; then
    echo "Restarting systemcalc..."
    if svc -t /service/dbus-systemcalc-py; then echo "Systemcalc restart successful."; else echo "ERROR: Systemcalc restart failed."; fi
fi

if [ "$NEED_RESTART" = "1" ]; then
    echo "Restarting Venus GUI..."
    sleep 2

    # Venus OS on Raspberry Pi exposes gui-v2 directly; some GX builds use
    # start-gui. Restart the service that exists on this device.
    if [ -e /service/gui-v2 ] || [ -L /service/gui-v2 ]; then
        if svc -t /service/gui-v2; then echo "GUI restart successful."; else echo "ERROR: GUI restart failed."; fi
    elif [ -e /service/start-gui ] || [ -L /service/start-gui ]; then
        if svc -t /service/start-gui; then echo "GUI restart successful."; else echo "ERROR: GUI restart failed."; fi
    else
        echo "WARNING: Could not find /service/gui-v2 or /service/start-gui."
    fi
fi



echo
echo "======================================"
echo "✅ Venus GUI Mods Complete"
echo "======================================"
