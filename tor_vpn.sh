#!/bin/bash

# =================CONFIGURATION=================
INTERFACE="Wi-Fi"   # Change to "Ethernet" if using a cable
TOR_IP="127.0.0.1"
TOR_PORT=9050
CONTROL_PORT=9051

# URL to check IP (JSON format is easier for parsing)
CHECK_URL="https://api.ipify.org"

# ===============================================

# Root check (required for changing DNS/IPv6 settings)
if [ "$EUID" -ne 0 ]; then 
  echo "❌ Please run this script with sudo:"
  echo "   sudo ./secure_tor.sh on"
  exit 1
fi

PID_FILE="/tmp/tor_rotator.pid"

function rotate_loop() {
    while true; do
        sleep 300 
        
        echo "🔄 [Rotator] Requesting new circuit..."
        echo -e 'AUTHENTICATE ""\nsignal NEWNYM\nQUIT' | nc localhost $CONTROL_PORT > /dev/null 2>&1
        
        sleep 10 
        
        NEW_IP=$(curl -s --socks5-hostname "$TOR_IP:$TOR_PORT" --connect-timeout 5 "$CHECK_URL")
        echo "✨ [Rotator] IP Changed to: $NEW_IP"
    done
}

function enable_tor() {
    echo "========================================"
    echo "🛡️  ACTIVATING SECURE TOR MODE"
    echo "========================================"

    # 1. Check if Tor is running
    if ! lsof -i :$TOR_PORT > /dev/null; then
        echo "⚠️  Tor is not running! Starting service..."
        # Start as a service (if installed via brew) or just tor
        brew services start tor 2>/dev/null || tor &
        sleep 5
    fi

    echo "🔍 Real IP (before change): $(curl -s --connect-timeout 3 $CHECK_URL)"

    # 2. Disable IPv6 (Critical to prevent leaks)
    echo "🚫 Blocking IPv6..."
    networksetup -setv6off "$INTERFACE"

    # 3. Set SOCKS5 Proxy
    echo "proxy Setting SOCKS5 proxy..."
    networksetup -setsocksfirewallproxy "$INTERFACE" "$TOR_IP" "$TOR_PORT"
    networksetup -setsocksfirewallproxystate "$INTERFACE" on

    # 4. DNS KILL SWITCH (Blackhole)
    echo "🕳️  Setting DNS Blackhole..."
    networksetup -setdnsservers "$INTERFACE" "127.0.0.1"

    # Clear DNS cache (so old records don't leak)
    echo "🧹 Clearing system DNS cache..."
    dscacheutil -flushcache; killall -HUP mDNSResponder

    sleep 3

    # 5. Connection Check
    echo "----------------------------------------"
    echo "🧐 Verifying anonymity..."
    
    # Check IP through Tor
    TOR_RES=$(curl -s --socks5-hostname "$TOR_IP:$TOR_PORT" --connect-timeout 5 "$CHECK_URL")
    
    if [ -z "$TOR_RES" ]; then
        echo "❌ ERROR: Tor is not responding. Internet might be blocked by DNS trap."
        echo "   Ensure Tor is running correctly."
        disable_tor
        exit 1
    else
        echo "✅ SUCCESS! Your new IP: $TOR_RES"
        echo "🔒 DNS leaks blocked (Direct DNS Traffic -> /dev/null)"
    fi

    # Start rotator
    rotate_loop &
    echo $! > "$PID_FILE"
    echo "----------------------------------------"
    echo "⚠️  WARNING: Browsers (Chrome/Safari) may still leak IP via WebRTC."
    echo "    Use Tor Browser for 100% safety."
}

function disable_tor() {
    echo "========================================"
    echo "🔓 DEACTIVATING SECURE TOR MODE"
    echo "========================================"

    # 1. Disable proxy
    networksetup -setsocksfirewallproxystate "$INTERFACE" off
    
    # 2. Reset DNS to Auto (from ISP)
    # "Empty" forces macOS to fetch DNS via DHCP
    networksetup -setdnsservers "$INTERFACE" "Empty"

    # 3. Re-enable IPv6
    networksetup -setv6automatic "$INTERFACE"

    # 4. Clear cache after Tor usage
    dscacheutil -flushcache; killall -HUP mDNSResponder

    # 5. Stop rotator
    if [ -f "$PID_FILE" ]; then
        kill $(cat "$PID_FILE") 2>/dev/null
        rm "$PID_FILE"
    fi

    echo "✅ Network settings restored."
    echo "🌍 Current IP: $(curl -s --connect-timeout 3 $CHECK_URL)"
    echo "========================================"
}

case "$1" in
    on)  enable_tor ;;
    off) disable_tor ;;
    *)   echo "Usage: sudo ./secure_tor.sh [on|off]" ;;
esac