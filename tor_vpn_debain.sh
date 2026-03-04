#!/bin/bash

# Fix PATH for Linux environment
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"

# =================CONFIGURATION=================
# Note: On Linux, system-wide SOCKS is often handled via Desktop Environment settings (GNOME/KDE)
TOR_IP="127.0.0.1"
TOR_PORT=9050
CONTROL_PORT=9051
CHECK_URL="https://api.ipify.org"
# ===============================================

# Minimalist logo
print_banner() {
    echo -e "\033[1;31m"
    echo "  [🩻] TOR VPN | SHADOW_MODE (LINUX DEBIAN)"
    echo -e "\033[0m"
    echo "----------------------------------------"
}

# Root privilege check
if [ "$(id -u)" -ne 0 ]; then 
  echo "❌ Error: Elevation required. Run: sudo $0 on"
  exit 1
fi

# Check for dependencies
check_deps() {
    for cmd in tor curl nc gsettings dbus-launch; do
        if ! command -v $cmd &> /dev/null; then
            echo "⚠️ Missing dependency: $cmd. Installing..."
            apt-get update && apt-get install -y tor curl netcat-openbsd dbus-x11
        fi
    done
}

rotate_loop() {
    USER_TTY="$1"
    [ -z "$USER_TTY" ] && USER_TTY=$(tty)

    echo -e "\n\033[1;35m⏳ [Rotator] ROTATOR STARTED! Changing IP every 300s...\033[0m" > "$USER_TTY"
    
    while true; do
        sleep 300
        # Signal Tor for a New Identity
        echo -e 'AUTHENTICATE ""\r\nSIGNAL NEWNYM\r\nQUIT' | nc -N 127.0.0.1 $CONTROL_PORT
        
        sleep 3 
        NEW_IP=$(curl -s --socks5-hostname "$TOR_IP:$TOR_PORT" --connect-timeout 7 "$CHECK_URL")
        
        if [ -n "$NEW_IP" ]; then
            echo -e "\033[1;32m🔄 [$(date +%H:%M:%S)] NEW IP: $NEW_IP\033[0m" > "$USER_TTY"
        else
            echo -e "\033[1;31m⚠️ [$(date +%H:%M:%S)] IP rotation requested, but failed to fetch new IP.\033[0m" > "$USER_TTY"
        fi
    done
}

enable_tor() {
    check_deps
    print_banner

    echo -n "🌍 Initializing... Your real IP: "
    REAL_IP=$(curl -s --connect-timeout 5 "$CHECK_URL")
    echo -e "\033[1;31m$REAL_IP\033[0m"

    # 1. Tor Service Verification (Linux uses systemd)
    if ! systemctl is-active --quiet tor; then
        echo "⚙️  Starting Tor service..."
        systemctl start tor
        sleep 3
    fi

    # 2. Debian/GNOME Network Hardening
    # This sets the proxy for the GNOME Desktop environment (system-wide for most apps)
    echo "🔒 Shielding network via gsettings..."
    
    # Run gsettings in dbus-run-session to avoid dconf "no dbus-launch" errors
    sudo -u $(logname) dbus-run-session gsettings set org.gnome.system.proxy mode 'manual'
    sudo -u $(logname) dbus-run-session gsettings set org.gnome.system.proxy.socks host "$TOR_IP"
    sudo -u $(logname) dbus-run-session gsettings set org.gnome.system.proxy.socks port $TOR_PORT
    
    # Flush DNS cache (Standard on modern Debian/Ubuntu)
    if command -v resolvectl &> /dev/null; then
        resolvectl flush-caches
    elif command -v systemd-resolve &> /dev/null; then
        systemd-resolve --flush-caches
    fi

    # 3. Encrypted Tunnel Verification
    echo -n "📡 Routing through Tor... "
    RES_DATA=$(curl -s -w "|%{time_total}" --socks5-hostname "$TOR_IP:$TOR_PORT" --connect-timeout 10 "$CHECK_URL")
    
    if [ -z "$RES_DATA" ] || [[ "$RES_DATA" == *"|0.000"* ]]; then
        echo -e "\033[1;31mFAILED\033[0m"
        disable_tor
        exit 1
    else
        NEW_IP=$(echo "$RES_DATA" | cut -d'|' -f1)
        LATENCY=$(echo "$RES_DATA" | cut -d'|' -f2)
        LATENCY_MS=$(echo "$LATENCY * 1000 / 1" | bc 2>/dev/null || awk "BEGIN {print int($LATENCY * 1000)}")
        
        echo -e "\033[1;33mSUCCESS\033[0m"
        echo -e "✅ TUNNEL ESTABLISHED: \033[1;33m$NEW_IP\033[0m (Ping: ${LATENCY_MS}ms)"
    fi

    # 4. Background Rotator Initialization
    CURRENT_TTY=$(tty)
    FULL_PATH=$(realpath "$0")

    bash "$FULL_PATH" __rotator "$CURRENT_TTY" &
    disown

    echo "----------------------------------------"
    echo -e "📝 \033[1;32mRotator is running in background!\033[0m"
    echo "   Logs will pop up in this window."
    echo "   Command to stop: sudo $0 off"
    echo "----------------------------------------"
}

disable_tor() {
    echo "🔓 Restoring system defaults..."
    
    # Revert GNOME Proxy settings
    sudo -u $(logname) dbus-run-session gsettings set org.gnome.system.proxy mode 'none'
    
    pkill -f "__rotator" 2>/dev/null
    echo "🛑 Shadow process killed."

    echo -n "🌍 System restored. Original IP: "
    echo "$(curl -s --connect-timeout 3 $CHECK_URL)"
}

# Main Command Router
case "$1" in
    on)  enable_tor ;;
    off) disable_tor ;;
    __rotator) rotate_loop "$2" ;;
    *)   echo "Usage: sudo $0 [on|off]" ;;
esac