#!/bin/bash
#
# Venus OS GUI v2 Mod Manager
# GUI Enhancements / Remote Console bundle management
#
# Version 1.19
#

set +e # Continue after individual mod failures.

MOD_VERSION="1.19"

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

write_svg()
{
    cat > "$ICON_DIR/$1" <<EOF
$2
EOF
}

install_sensor_icons()
{
    echo "Installing custom status bar icons..."

    mkdir -p "$ICON_DIR"

    # White icons
    write_svg temp.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11L12 3l9 8"/><path d="M5 10v10h14V10"/><path d="M9 21V13h6v8"/></svg>'

    write_svg external.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18"/><path d="M12 3a15 15 0 0 1 0 18"/><path d="M5 5a15 15 0 0 1 14 14"/></svg>'

    write_svg snowflake.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(12,12)"><g id="arm"><line x1="0" y1="-10" x2="0" y2="0"/><line x1="-2" y1="-8" x2="0" y2="-10"/><line x1="2" y1="-8" x2="0" y2="-10"/></g><use href="#arm" transform="rotate(60)"/><use href="#arm" transform="rotate(120)"/><use href="#arm" transform="rotate(180)"/><use href="#arm" transform="rotate(240)"/><use href="#arm" transform="rotate(300)"/></g></svg>'

    write_svg water.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2s-5 5-5 8a5 5 0 1 0 10 0c0-3-5-8-5-8zM12 20a3 3 0 0 1-3-3c0-2 2-5 3-6 1 1 3 4 3 6a3 3 0 0 1-3 3z"/></svg>'

    # Black icons
    write_svg tempB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11L12 3l9 8"/><path d="M5 10v10h14V10"/><path d="M9 21V13h6v8"/></svg>'

    write_svg externalB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18"/><path d="M12 3a15 15 0 0 1 0 18"/><path d="M5 5a15 15 0 0 1 14 14"/></svg>'

    write_svg snowflakeB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(12,12)"><g id="arm"><line x1="0" y1="-10" x2="0" y2="0"/><line x1="-2" y1="-8" x2="0" y2="-10"/><line x1="2" y1="-8" x2="0" y2="-10"/></g><use href="#arm" transform="rotate(60)"/><use href="#arm" transform="rotate(120)"/><use href="#arm" transform="rotate(180)"/><use href="#arm" transform="rotate(240)"/><use href="#arm" transform="rotate(300)"/></g></svg>'

    write_svg waterB.svg '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="black" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2s-5 5-5 8a5 5 0 1 0 10 0c0-3-5-8-5-8zM12 20a3 3 0 0 1-3-3c0-2 2-5 3-6 1 1 3 4 3 6a3 3 0 0 1-3 3z"/></svg>'

    echo "Custom icons installed."
}

remove_sensor_icons()
{
    echo "Removing custom status bar icons..."

    rm -f "$ICON_DIR"/temp*.svg \
          "$ICON_DIR"/external*.svg \
          "$ICON_DIR"/snowflake*.svg \
          "$ICON_DIR"/water*.svg

    rmdir "$ICON_DIR" 2>/dev/null || true
}


# ============================================================
# Optional overlay-fs installation
# ============================================================

GUI_ROOT="$ORIG_GUI"

USE_OVERLAY=0

if [ ! -d "$OVERLAY_APP" ]; then
    echo
    echo "Overlay-fs is not currently installed."
    echo
    echo "Overlay-fs protects Venus OS system files by keeping modifications"
    echo "in a separate writable layer rather than changing the base filesystem."
    echo
    echo "1) Install and use overlay-fs (recommended)"
    echo "2) Continue without overlay-fs"
    echo
    read -r -p "$(printf '%b' "${CYAN}Choose [1/2] (default 1): ${RESET}")" OVERLAY_CHOICE
    OVERLAY_CHOICE="${OVERLAY_CHOICE:-1}"

    case "$OVERLAY_CHOICE" in
        1)
            echo
            echo "Checking required download tools..."
            for TOOL in wget unzip rsync; do
                if ! command -v "$TOOL" >/dev/null 2>&1; then
                    echo "ERROR: Required command '$TOOL' is not available."
                    exit 1
                fi
            done

            OVERLAY_INSTALL="/tmp/install_overlay-fs.sh"
            OVERLAY_INSTALL_URL="https://raw.githubusercontent.com/Sarah-1331/venus-os_overlay-fs/master/install.sh"

            echo "Downloading overlay-fs installer..."
            wget -O "$OVERLAY_INSTALL" "$OVERLAY_INSTALL_URL"
            if [ ! -s "$OVERLAY_INSTALL" ]; then
                echo "ERROR: Could not download overlay-fs installer."
                exit 1
            fi

            echo "Installing overlay-fs..."
            bash "$OVERLAY_INSTALL"
            rm -f "$OVERLAY_INSTALL"

            if [ ! -d "$OVERLAY_APP" ]; then
                echo "ERROR: overlay-fs installation did not create $OVERLAY_APP"
                exit 1
            fi
            USE_OVERLAY=1
            ;;
        2)
            echo
            echo "Continuing without overlay-fs."
            echo "Changes will be written directly to the Venus OS filesystem."
            ;;
        *)
            echo "Invalid selection. Please run the installer again and choose 1 or 2."
            exit 1
            ;;
    esac
else
    GUI_REGISTERED=0
    SYSTEMCALC_REGISTERED=0

    if [ -f "$OVERLAY_CONF" ]; then
        grep -qF "gui-v2-mod-manager" "$OVERLAY_CONF" && GUI_REGISTERED=1
        grep -qF "gui-v2-mod-manager-systemcalc" "$OVERLAY_CONF" && SYSTEMCALC_REGISTERED=1
    fi

    if [ "$GUI_REGISTERED" = "1" ] && [ "$SYSTEMCALC_REGISTERED" = "1" ]; then
        echo "This Mod Manager is already registered with overlay-fs."
        USE_OVERLAY=1
    else
        echo
        echo "An overlay-fs installation already exists."
        echo "This Mod Manager is not fully registered with it."
        echo
        echo "1) Use the existing overlay-fs installation (recommended)"
        echo "2) Continue without overlay-fs"
        echo
        read -r -p "Choose [1/2] (default 1): " OVERLAY_CHOICE
        OVERLAY_CHOICE="${OVERLAY_CHOICE:-1}"

        case "$OVERLAY_CHOICE" in
            1)
                USE_OVERLAY=1
                ;;
            2)
                echo
                echo "Continuing without overlay-fs."
                echo "Existing shared overlay-fs installation will be left untouched."
                echo "Changes will be written directly to the Venus OS filesystem."
                ;;
            *)
                echo "Invalid selection. Please run the installer again and choose 1 or 2."
                exit 1
                ;;
        esac
    fi
fi

# ============================================================
# Detect and prepare overlay-fs
# ============================================================

# overlay-fs exposes the merged filesystem at the ORIGINAL directory path.
# Never use .../upper as GUI_ROOT: upper contains only changed files.
GUI_ROOT="$ORIG_GUI"

if [ "$USE_OVERLAY" = "1" ] && [ -d "$OVERLAY_APP" ]; then
    echo "Overlay-fs installation found; enabling it for this Mod Manager."

    for REQUIRED in "$OVERLAY_ADD" "$OVERLAY_ENABLE" "$OVERLAY_CHECK"; do
        if [ ! -f "$REQUIRED" ]; then
            echo "ERROR: Overlay-fs is present but a required helper is missing:"
            echo "$REQUIRED"
            exit 1
        fi
    done

    # Register both directories used by this manager. The systemcalc code
    # lives outside gui-v2 and needs its own overlay mapping.
    bash "$OVERLAY_ADD" gui-v2-mod-manager "$ORIG_GUI"
    bash "$OVERLAY_ADD" gui-v2-mod-manager-systemcalc "$SYSTEMCALC_DIR"

    # Re-enable overlays in case registrations existed but had been disabled.
    bash "$OVERLAY_ENABLE"

    overlay_path_is_active()
    {
        local dir="$1"
        while [ "$dir" != "/" ]; do
            if bash "$OVERLAY_CHECK" "$dir" >/dev/null 2>&1; then
                return 0
            fi
            dir="$(dirname "$dir")"
        done
        return 1
    }

    if ! overlay_path_is_active "$ORIG_GUI"; then
        echo "ERROR: GUI v2 is not covered by an active overlay-fs mount."
        echo "No files have been modified."
        exit 1
    fi

    if ! overlay_path_is_active "$SYSTEMCALC_DIR"; then
        echo "ERROR: dbus-systemcalc-py is not covered by an active overlay-fs mount."
        echo "No files have been modified."
        exit 1
    fi

    echo "Overlay-fs is active for GUI v2 and systemcalc."
else
    echo "Overlay-fs not selected; using the standard Venus OS directories."
    echo "Changes will be made directly to the root filesystem."
fi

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
    FILE="$1"
    NAME="$2"

    if [ -f "$FILE" ]; then

        BACKUP="$FILE.bak-$NAME-$(date +%Y%m%d-%H%M%S)"

        cp "$FILE" "$BACKUP"

        echo "Backup:"
        echo "$BACKUP"

    else
        echo "⚠ File not found:"
        echo "$FILE"
    fi
}


# ============================================================
# Restore latest backup
# ============================================================

restore_file()
{
    FILE="$1"
    NAME="$2"

    BACKUP=$(ls -t "$FILE.bak-$NAME-"* 2>/dev/null | head -n1 || true)

    if [ -f "$BACKUP" ]; then

        cp "$BACKUP" "$FILE"

        echo "Restored:"
        echo "$FILE"

        echo "Removing backup:"
        echo "$BACKUP"

        rm -f "$BACKUP"

        NEED_RESTART=1

    else

        echo "⚠ No backup found for:"
        echo "$FILE"

    fi
}



# ============================================================
# Mod detection
# ============================================================

battery_installed()
{
    compgen -G "$SYSTEMCALC.bak-ttg-*" > /dev/null &&
        grep -qF "ttg = self._dbusmonitor.get_value" "$SYSTEMCALC"
}


sensors_installed()
{
    compgen -G "$STATUSBAR_LANDSCAPE.bak-sensors-*" > /dev/null &&
        grep -qF "id: liveSensorRow" "$STATUSBAR_LANDSCAPE"
}


ac_input_installed()
{
    compgen -G "$ACINPUT.bak-ac-*" > /dev/null &&
        grep -qF "id: liveValuesArea" "$ACINPUT"
}


ac_loads_installed()
{
    compgen -G "$ACLOADS.bak-ac-*" > /dev/null &&
        grep -qF "id: contentRoot" "$ACLOADS"
}

solar_installed()
{
    compgen -G "$SOLAR.bak-solar-*" > /dev/null &&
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

    backup_file "$SYSTEMCALC" "ttg"

    python3 - "$SYSTEMCALC" <<'PY'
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

    python3 -c "compile(open('$SYSTEMCALC').read(), '$SYSTEMCALC', 'exec')"

    echo "✅ Systemcalc syntax OK"

    NEED_SYSTEMCALC_RESTART=1
}


remove_battery()
{
    echo
    echo "Removing Battery Time Estimator..."
    echo

    restore_file "$SYSTEMCALC" "ttg"

    NEED_SYSTEMCALC_RESTART=1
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

    backup_file "$STATUSBAR_LANDSCAPE" "sensors"

    install_sensor_icons

    python3 - "$STATUSBAR_LANDSCAPE" <<'PY'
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

if marker not in data:
    print("❌ Could not find StatusBar_Landscape insertion point")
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

    NEED_RESTART=1

    echo "Sensors installed"
}




remove_sensors()
{

echo "Removing Live Sensor Status Bar"

restore_file "$STATUSBAR_LANDSCAPE" "sensors"

remove_sensor_icons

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
    backup_file "$ACINPUT" "ac"

    ac_widget_transform "$ACINPUT" apply input "$VEbus_SERVICE"

    if [ "$?" -eq 0 ]; then
        echo "AC Input installed"
        NEED_RESTART=1
    else
        echo "FAILED: AC Input was not installed. Removing the unused backup."
        rm -f "$BACKUP"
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
    backup_file "$ACLOADS" "ac"

    ac_widget_transform "$ACLOADS" apply loads "$VEbus_SERVICE"

    if [ "$?" -eq 0 ]; then
        NEED_RESTART=1
        echo "AC Loads installed"
    else
        echo "FAILED: AC Loads was not installed. Removing the unused backup."
        rm -f "$BACKUP"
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

    backup_file "$SOLAR" "solar"

    python3 - "$SOLAR" <<'PY'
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

    NEED_RESTART=1

    echo "Solar Widget Size installed"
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


restore_file "$ACINPUT" "ac"

restore_file "$ACLOADS" "ac"


}
# ============================================================
# Remove this mod's overlay-fs registrations
# ============================================================

remove_overlay_registrations()
{
    if [ ! -d "$OVERLAY_APP" ]; then
        echo "overlay-fs is not installed - no overlay registrations to remove."
        return 0
    fi

    if [ ! -f "$OVERLAY_REMOVE" ] || [ ! -f "$OVERLAY_CONF" ]; then
        echo "WARNING: overlay-fs removal helper or configuration is missing."
        echo "The mod files have been restored, but overlay registrations were left unchanged."
        return 1
    fi

    echo
    echo "Removing GUI Mod Manager overlay registrations..."

    GUI_SERVICE=""

    if [ -e /service/gui-v2 ] || [ -L /service/gui-v2 ]; then
        GUI_SERVICE="/service/gui-v2"
    elif [ -e /service/start-gui ] || [ -L /service/start-gui ]; then
        GUI_SERVICE="/service/start-gui"
    fi

    GUI_STOPPED=0
    SYSTEMCALC_STOPPED=0

    if grep -qF "gui-v2-mod-manager" "$OVERLAY_CONF"; then
        if [ -n "$GUI_SERVICE" ]; then
            echo "Stopping Venus GUI before removing overlay..."
            svc -d "$GUI_SERVICE"
            GUI_STOPPED=1
            sleep 3
        else
            echo "WARNING: GUI service not found; cannot stop it before unmount."
        fi

        bash "$OVERLAY_REMOVE" gui-v2-mod-manager
    else
        echo "GUI overlay registration is already absent."
    fi

    if grep -qF "gui-v2-mod-manager-systemcalc" "$OVERLAY_CONF"; then
        bash "$OVERLAY_REMOVE" gui-v2-mod-manager-systemcalc
    else
        echo "Systemcalc overlay registration is already absent."
    fi

    echo
    echo "GUI MOD REMOVAL COMPLETE"
    echo "The Mod Manager's GUI modifications and its overlay registrations have been removed."
    echo

    OTHER_APPS="$(awk '
        /^\// && NF >= 2 {
            count = split($2, names, ",")
            for (i = 1; i <= count; i++) {
                if (names[i] != "" && names[i] != "gui-v2-mod-manager" && names[i] != "gui-v2-mod-manager-systemcalc")
                    print names[i]
            }
        }
    ' "$OVERLAY_CONF" | sort -u)"

    if [ -n "$OTHER_APPS" ]; then
        echo "The following other applications are registered with overlay-fs:"
        printf '%s\n' "$OTHER_APPS" | while IFS= read -r APP_NAME; do
            [ -n "$APP_NAME" ] && echo "  - $APP_NAME"
        done
        echo
        echo "Uninstalling overlay-fs will disable these applications' overlays"
        echo "and delete ALL overlay data belonging to the shared overlay-fs installation."
    else
        echo "No other application registrations were found."
        echo "Uninstalling overlay-fs will delete all overlay data."
    fi

    if [ ! -f "$OVERLAY_UNINSTALL" ]; then
        echo
        echo "WARNING: overlay-fs uninstall script not found:"
        echo "$OVERLAY_UNINSTALL"
        echo "The shared overlay-fs installation has been left in place."
    else
        echo
        read -r -p "Completely uninstall overlay-fs and delete ALL overlay data? [y/N]: " CONFIRM_FULL_REMOVE

        case "$CONFIRM_FULL_REMOVE" in
            y|Y|yes|YES|Yes)
                echo
                echo "Stopping systemcalc before completely removing overlay-fs..."
                if [ -e /service/dbus-systemcalc-py ] || [ -L /service/dbus-systemcalc-py ]; then
                    svc -d /service/dbus-systemcalc-py
                    SYSTEMCALC_STOPPED=1
                fi

                echo "Running the overlay-fs uninstall procedure..."
                bash "$OVERLAY_UNINSTALL" --yes

                if [ -d "$OVERLAY_APP" ]; then
                    echo "WARNING: overlay-fs uninstall procedure finished, but the installation directory still exists."
                else
                    echo "overlay-fs installation directory has been removed."
                fi

                if [ "$SYSTEMCALC_STOPPED" = "1" ]; then
                    echo "Starting systemcalc..."
                    svc -u /service/dbus-systemcalc-py
                    SYSTEMCALC_STOPPED=0
                    NEED_SYSTEMCALC_RESTART=0
                fi
                ;;
            *)
                echo "Full overlay-fs removal cancelled; shared installation and data have been preserved."
                ;;
        esac
    fi

    if [ "$GUI_STOPPED" = "1" ]; then
        echo "Starting Venus GUI..."
        svc -u "$GUI_SERVICE"
        NEED_RESTART=0
    else
        NEED_RESTART=1
    fi

    if [ "$SYSTEMCALC_STOPPED" = "0" ]; then
        NEED_SYSTEMCALC_RESTART=1
    fi
}


# ============================================================
# Remote Console all-in-one package (separate from local GUI mods)
# ============================================================

REMOTE_TARGET="/var/www/venus/gui-v2"
REMOTE_STATE="/data/gui-v2-mod-manager/remote-console"
REMOTE_BACKUP="$REMOTE_STATE/original"
REMOTE_STAGE="$REMOTE_TARGET.mod-manager-stage"
REMOTE_MARKER=".gui-v2-mod-manager-remote-console"

REMOTE_MANIFEST_ROOT="https://raw.githubusercontent.com/Sarah-1331/Gui_v2-Remote-Console/main"

remote_console_version()
{
    local version_file version
    for version_file in /opt/victronenergy/version /etc/venus/version; do
        [ -r "$version_file" ] || continue
        version="$(sed -n 's/.*\\(3\\.[0-9][0-9]*\\).*/\\1/p' "$version_file" | head -n 1)"
        if [ -n "$version" ]; then
            printf '%s\\n' "$version"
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
    local index_file manifest_file manifest_path encoded_path manifest_url details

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
    checksum = package["sha256"]
    prefix = "https://github.com/Sarah-1331/Gui_v2-Remote-Console/releases/download/"
    if not isinstance(url, str) or not url.startswith(prefix):
        raise ValueError("Package URL is outside the trusted Remote Console releases")
    if not isinstance(filename, str) or filename != os.path.basename(filename) or not filename.endswith(".tar.gz"):
        raise ValueError("Package filename is invalid")
    if not isinstance(checksum, str) or not re.fullmatch(r"[0-9a-fA-F]{64}", checksum):
        raise ValueError("Package SHA-256 is invalid")
    print(url + "|" + checksum.lower() + "|" + filename)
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
    printf '%s\\n' "$details"
}

remote_console_installed()
{
    [ -f "$REMOTE_TARGET/$REMOTE_MARKER" ]
}

install_remote_console()
{
    local version url checksum archive old_target
    version="$(remote_console_version)" || {
        echo "Remote Console package not changed: Venus OS version is unsupported."
        return 1
    }

    if remote_console_installed; then
        echo "Remote Console modifications are already installed."
        return 0
    fi

    if [ ! -d "$REMOTE_TARGET" ]; then
        echo "ERROR: Remote Console directory not found: $REMOTE_TARGET"
        return 1
    fi

    if [ -e "$REMOTE_BACKUP" ]; then
        echo "ERROR: A previous Remote Console backup already exists."
        echo "Refusing to overwrite it. Check $REMOTE_STATE before continuing."
        return 1
    fi

    for command_name in wget sha256sum tar gzip python3 sed head; do
        if ! command -v "$command_name" >/dev/null 2>&1; then
            echo "ERROR: Required command '$command_name' is unavailable."
            return 1
        fi
    done

    local package_details filename
    package_details="$(remote_console_package_details "$version")" || return 1
    IFS='|' read -r url checksum filename <<< "$package_details"
    if [ -z "$url" ] || [ -z "$checksum" ] || [ -z "$filename" ]; then
        echo "ERROR: Remote Console package selection failed for Venus OS $version."
        return 1
    fi

    archive="/tmp/$filename"
    rm -f "$archive"
    rm -rf "$REMOTE_STAGE"
    mkdir -p "$REMOTE_STATE" || return 1

    echo "Downloading Remote Console package for Venus OS $version..."
    if ! wget -O "$archive" "$url"; then
        rm -f "$archive"
        echo "ERROR: Remote Console download failed."
        return 1
    fi

    if [ "$(sha256sum "$archive" | awk '{print $1}')" != "$checksum" ]; then
        rm -f "$archive"
        echo "ERROR: Remote Console package checksum does not match."
        return 1
    fi

    if ! gzip -t "$archive" || ! tar -tzf "$archive" >/dev/null 2>&1; then
        rm -f "$archive"
        echo "ERROR: Remote Console package is not a valid archive."
        return 1
    fi

    mkdir -p "$REMOTE_STAGE" || return 1
    if ! tar -xzf "$archive" -C "$REMOTE_STAGE"; then
        rm -rf "$REMOTE_STAGE"
        rm -f "$archive"
        echo "ERROR: Could not extract Remote Console package."
        return 1
    fi
    rm -f "$archive"

    for required_file in index.html venus-gui-v2.js qtloader.js venus-gui-v2.wasm.gz venus-gui-v2.wasm.sha256; do
        if [ ! -s "$REMOTE_STAGE/$required_file" ]; then
            rm -rf "$REMOTE_STAGE"
            echo "ERROR: Remote Console package is missing $required_file."
            return 1
        fi
    done
    if [ ! -d "$REMOTE_STAGE/icons" ] || ! gzip -t "$REMOTE_STAGE/venus-gui-v2.wasm.gz"; then
        rm -rf "$REMOTE_STAGE"
        echo "ERROR: Remote Console package validation failed."
        return 1
    fi

    printf 'Installed by GUI v2 Mod Manager\nVenus OS: %s\n' "$version" > "$REMOTE_STAGE/$REMOTE_MARKER"

    # Preserve the original Remote Console package independently of local GUI mods.
    if ! cp -a "$REMOTE_TARGET" "$REMOTE_BACKUP"; then
        rm -rf "$REMOTE_STAGE" "$REMOTE_BACKUP"
        echo "ERROR: Could not back up the original Remote Console package."
        return 1
    fi

    old_target="$REMOTE_TARGET.mod-manager-old"
    rm -rf "$old_target"
    if ! mv "$REMOTE_TARGET" "$old_target"; then
        rm -rf "$REMOTE_STAGE" "$REMOTE_BACKUP"
        echo "ERROR: Could not stage the current Remote Console package."
        return 1
    fi
    if ! mv "$REMOTE_STAGE" "$REMOTE_TARGET"; then
        mv "$old_target" "$REMOTE_TARGET"
        rm -rf "$REMOTE_BACKUP" "$REMOTE_STAGE"
        echo "ERROR: Could not install Remote Console package; original restored."
        return 1
    fi

    rm -rf "$old_target"
    echo "Remote Console modifications for Venus OS $version installed."
    if [ -e /service/vrmlogger ]; then
        svc -t /service/vrmlogger
    else
        echo "WARNING: /service/vrmlogger not found; reload Remote Console manually."
    fi
}

remove_remote_console()
{
    local restore_stage old_target
    if ! remote_console_installed; then
        echo "Remote Console modifications are not marked as installed."
        echo "No files were changed."
        return 0
    fi
    if [ ! -d "$REMOTE_BACKUP" ]; then
        echo "ERROR: Original Remote Console backup is missing."
        echo "No files were changed."
        return 1
    fi

    restore_stage="$REMOTE_TARGET.mod-manager-restore"
    old_target="$REMOTE_TARGET.mod-manager-removing"
    rm -rf "$restore_stage" "$old_target"

    if ! cp -a "$REMOTE_BACKUP" "$restore_stage"; then
        rm -rf "$restore_stage"
        echo "ERROR: Could not prepare the original Remote Console package."
        return 1
    fi
    if ! mv "$REMOTE_TARGET" "$old_target"; then
        rm -rf "$restore_stage"
        echo "ERROR: Could not stage the modified Remote Console package."
        return 1
    fi
    if ! mv "$restore_stage" "$REMOTE_TARGET"; then
        mv "$old_target" "$REMOTE_TARGET"
        rm -rf "$restore_stage"
        echo "ERROR: Could not restore the original package; modified package put back."
        return 1
    fi

    rm -rf "$old_target" "$REMOTE_BACKUP" "$REMOTE_STATE"
    echo "Original Remote Console package restored."
    if [ -e /service/vrmlogger ]; then
        svc -t /service/vrmlogger
    else
        echo "WARNING: /service/vrmlogger not found; reload Remote Console manually."
    fi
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
echo

if battery_installed; then
    echo "1) Battery Time Estimator (TTG)  ✅ Installed"
else
    echo "1) Battery Time Estimator (TTG)  ❌ Not Installed"
fi

# Treat AC Input and AC Loads as separate checks. The combined bundle
# also includes the independently packaged Remote Console modification.
GUI_ENHANCEMENTS_COUNT=0
sensors_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
ac_input_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
ac_loads_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
solar_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))
remote_console_installed && GUI_ENHANCEMENTS_COUNT=$((GUI_ENHANCEMENTS_COUNT + 1))

if [ "$GUI_ENHANCEMENTS_COUNT" -eq 5 ]; then
    echo "2) GUI Enhancements              ✅ Installed"
elif [ "$GUI_ENHANCEMENTS_COUNT" -gt 0 ]; then
    echo "2) GUI Enhancements              ⚠ Partially Installed ($GUI_ENHANCEMENTS_COUNT/5)"
else
    echo "2) GUI Enhancements              ❌ Not Installed"
fi
echo "   - Smaller Solar Widget"
echo "   - AC Input / Output Enhancements"
echo "   - Live Sensor Status Bar"
echo "   - Remote Console versions of these enhancements"

echo
echo "--------------------------------------"
echo "3) Install All"
echo "4) Remove All"
echo "5) Exit"
echo

read -r -p "$(printf '%b' "${CYAN}${BOLD}Select an option: ${RESET}")" OPTION

case "$OPTION" in
1)
    if battery_installed; then
        remove_battery
    else
        install_battery
    fi
;;

2)
    if [ "$GUI_ENHANCEMENTS_COUNT" -gt 0 ]; then
        echo
        echo "Removing installed GUI Enhancements..."
        if sensors_installed; then remove_sensors; fi
        if ac_input_installed || ac_loads_installed; then remove_ac; fi
        if solar_installed; then remove_solar; fi
        if remote_console_installed; then remove_remote_console; fi
        echo
        echo "GUI Enhancements removal pass complete."
    else
        preflight_all
        echo "Installing GUI Enhancements and Remote Console Mods..."
        if [ "$PREFLIGHT_SENSORS" = "1" ]; then install_sensors; fi
        if [ "$PREFLIGHT_AC_INPUT" = "1" ] || [ "$PREFLIGHT_AC_LOADS" = "1" ]; then install_ac; fi
        if [ "$PREFLIGHT_SOLAR" = "1" ]; then install_solar; fi
        if ! remote_console_installed; then install_remote_console; fi
        echo
        echo "GUI Enhancements installation pass complete."
        report_preflight_skips
    fi
;;

3)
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

4)
    echo
    echo "Removing all Mod Manager modifications..."
    echo

    if battery_installed; then remove_battery; else echo "Battery Time Estimator not installed - skipping"; fi
    if sensors_installed; then remove_sensors; else echo "Live Sensor Status Bar not installed - skipping"; fi
    if ac_input_installed || ac_loads_installed; then remove_ac; else echo "AC Widget Enhancements not installed - skipping"; fi
    if solar_installed; then remove_solar; else echo "Smaller Solar Widget not installed - skipping"; fi
    if remote_console_installed; then remove_remote_console; else echo "Remote Console Mods not installed - skipping"; fi

    # Keep the existing overlay-fs registration removal and full-uninstall
    # warning/confirmation sequence unchanged.
    remove_overlay_registrations
;;

5)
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
