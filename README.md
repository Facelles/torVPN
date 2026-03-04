# 🛡️ Tor VPN Switcher & IP Rotator (macOS & Debian)

A robust Bash script suite that routes your system traffic through the Tor network, providing a system-wide proxy with automatic IP rotation and DNS leak protection. Support is available for both macOS and Debian-based Linux systems.

## 🚀 Features

- **System-Wide Proxy:** Automatically configures network settings strictly to use SOCKS5 (localhost:9050).
- **Auto IP Rotation:** Requests a new Tor circuit (new IP address) every **5 minutes** while running in the background.
- **DNS Leak Protection:**
  - **macOS:** Sets a "DNS Blackhole" to prevent your ISP from seeing DNS requests.
  - **Debian:** Flushes DNS cache securely via standard system tools.
- **IPv6 Blocking (macOS):** Temporarily disables IPv6 to prevent traffic leaks.
- **Shadow Mode Process:** Runs the rotation loop as a detached background process to free up your terminal space.

## 📋 Prerequisites

### macOS (Apple Silicon & Intel)

1. **Tor** installed via Homebrew:

   ```bash
   brew install tor
   ```

2. **Tor Configuration:**
   Ensure your `torrc` file (usually at `/usr/local/etc/tor/torrc` or `/opt/homebrew/etc/tor/torrc`) has the Control Port enabled:
   ```text
   ControlPort 9051
   CookieAuthentication 0
   ```

### Debian-based Linux (Ubuntu, Debian, etc.)

1. The script will automatically check and install missing core dependencies (`tor`, `curl`, `netcat-openbsd`) via `apt-get` on its first run.
2. Ensure your `torrc` file (typically at `/etc/tor/torrc`) has the Control Port enabled similar to macOS:
   ```text
   ControlPort 9051
   CookieAuthentication 0
   ```

_(Note: If `CookieAuthentication` is set to 1, additional script configuration is required)._

## ⚙️ Configuration

Open the script you intend to use (`tor_vpn.sh` or `tor_vpn_debain.sh`) to verify configuration.

**For macOS (`tor_vpn.sh`):**
Check the `INTERFACE` variable at the top.

- Default is `"Wi-Fi"`.
- Change to `"Ethernet"` if you are using a wired connection.

```bash
INTERFACE="Wi-Fi"
```

## 🛠 Usage

1. **Make the script executable (first time only):**

```bash
# For macOS
chmod +x tor_vpn.sh

# For Debian/Linux
chmod +x tor_vpn_debain.sh
```

2. **Turn ON (Secure/Shadow Mode):**

```bash
# For macOS
sudo ./tor_vpn.sh on

# For Debian/Linux
sudo ./tor_vpn_debain.sh on
```

_Verifies IP, sets proxy, limits network paths, and starts the background IP rotator._

3. **Turn OFF (Normal Mode):**

```bash
# For macOS
sudo ./tor_vpn.sh off

# For Debian/Linux
sudo ./tor_vpn_debain.sh off
```

_Restores default DNS, system proxy settings, re-enables interfaces (where applicable), stops the shadow rotator, and clears the cache._
