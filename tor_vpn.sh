#!/bin/bash

# Fix PATH for sudo/root execution (ensures brew, tor, etc. are found)
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
# =================CONFIGURATION=================
INTERFACE="Wi-Fi"
TOR_IP="127.0.0.1"
TOR_PORT=9050
CONTROL_PORT=9051
CHECK_URL="https://api.ipify.org"
# ===============================================

# Minimalist logo
print_banner() {
    # clear (Removed to preserve error logs)
    echo -e "\033[1;31m"
    echo "  [🩻] TOR VPN | SHADOW_MODE"
    echo -e "\033[0m"
    echo "----------------------------------------"
}

# Root privilege check
if [ "$(id -u)" -ne 0 ]; then 
  echo "❌ Error: Elevation required. Run: sudo $0 on"
  exit 1
fi

rotate_loop() {
    USER_TTY="$1"
    
    if [ -z "$USER_TTY" ]; then
        USER_TTY=$(tty)
    fi

    echo -e "\n\033[1;35m⏳ [Rotator] ROTATOR STARTED! Changing IP every 300s...\033[0m" > "$USER_TTY"
    
    while true; do
        sleep 300
        
        echo -e 'AUTHENTICATE ""\r\nSIGNAL NEWNYM\r\nQUIT' | nc 127.0.0.1 $CONTROL_PORT
        
        sleep 3 
        
        NEW_IP=$(curl -s --socks5-hostname "$TOR_IP:$TOR_PORT" --connect-timeout 7 "$CHECK_URL")
        
        if [ -n "$NEW_IP" ]; then
            echo -e "\033[1;32m🔄 [$(date +%H:%M:%S)] NEW IP: $NEW_IP\033[0m" > "$USER_TTY"
        else
            echo -e "\033[1;31m⚠️ [$(date +%H:%M:%S)] IP rotation requested, but failed to fetch new IP.\033[0m" > "$USER_TTY"
        fi
    done
}
function enable_tor() {
    print_banner

    echo -n "🌍 Initializing... Your real IP: "
    REAL_IP=$(curl -s --connect-timeout 5 "$CHECK_URL")
    echo -e "\033[1;31m$REAL_IP\033[0m"

    # 1. Tor Service Verification
    if ! lsof -i :$TOR_PORT > /dev/null; then
        echo "⚙️  Starting Tor service..."
        brew services start tor || tor &
        sleep 5
    fi

    # 2. macOS Network Hardening
    echo "🔒 Shielding network interface..."
    networksetup -setv6off "$INTERFACE"
    networksetup -setsocksfirewallproxy "$INTERFACE" "$TOR_IP" "$TOR_PORT"
    networksetup -setsocksfirewallproxystate "$INTERFACE" on
    networksetup -setdnsservers "$INTERFACE" "127.0.0.1"
    
    # Flush DNS cache to prevent leaks
    dscacheutil -flushcache; killall -HUP mDNSResponder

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
        LATENCY_MS=$(LC_ALL=C awk "BEGIN {print int($LATENCY * 1000)}")
        
        echo -e "\033[1;33mSUCCESS\033[0m"
        echo -e "✅ TUNNEL ESTABLISHED: \033[1;33m$NEW_IP\033[0m (Ping: ${LATENCY_MS}ms)"
    fi

    # 4. Background Rotator Initialization (БЕЗ ТИМЧАСОВИХ ФАЙЛІВ)
    CURRENT_TTY=$(tty)
    
    SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
    SCRIPT_NAME=$(basename "$0")
    FULL_PATH="$SCRIPT_DIR/$SCRIPT_NAME"

    bash "$FULL_PATH" __rotator "$CURRENT_TTY" &
    
    disown

    echo "----------------------------------------"
    echo -e "📝 \033[1;32mRotator is running in background!\033[0m"
    echo "   Logs will pop up in this window."
    echo "   Command to stop: sudo $0 off"
    echo "----------------------------------------"
}

function disable_tor() {
    echo "🔓 Restoring system defaults..."
    
    # Revert Network Services
    networksetup -setsocksfirewallproxystate "$INTERFACE" off
    networksetup -setdnsservers "$INTERFACE" "Empty"
    networksetup -setv6automatic "$INTERFACE"
    
    pkill -f "__rotator" 2>/dev/null
    echo "🛑 Shadow process killed."

    echo -n "🌍 System restored. Original IP: "
    echo "$(curl -s --connect-timeout 3 $CHECK_URL)"
}
# Main Command Router
case "$1" in
    on)  enable_tor ;;
    off) disable_tor ;;
    __rotator) rotate_loop "$2" ;; # Hidden internal command for the detached process
    *)   echo "Usage: sudo $0 [on|off]" ;;
esac
