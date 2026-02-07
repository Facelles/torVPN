
```markdown
# 🛡️ macOS Tor VPN Switcher & IP Rotator

A robust Bash script that routes your macOS system traffic through the Tor network, providing a system-wide proxy with automatic IP rotation and DNS leak protection.

## 🚀 Features

- **System-Wide Proxy:** Automatically configures macOS network settings to use SOCKS5 (localhost:9050).
- **Auto IP Rotation:** Requests a new Tor circuit (new IP address) every **5 minutes**.
- **DNS Leak Protection:** Sets a "DNS Blackhole" to prevent your ISP from seeing DNS requests.
- **IPv6 Blocking:** Temporarily disables IPv6 to prevent traffic leaks.
- **Cache Clearing:** Flushes system DNS cache on start and stop to ensure a clean state.

## 📋 Prerequisites

1. **macOS** (Tested on Apple Silicon & Intel).
2. **Tor** installed via Homebrew:
   ```bash
   brew install tor

```

3. **Tor Configuration:**
Ensure your `torrc` file (usually at `/usr/local/etc/tor/torrc` or `/opt/homebrew/etc/tor/torrc`) has the Control Port enabled for the rotator to work:
```text
ControlPort 9051
CookieAuthentication 0

```


*(Note: If `CookieAuthentication` is 1, additional script configuration is required).*

## ⚙️ Configuration

Open `secure_tor.sh` and check the `INTERFACE` variable at the top.

* Default is `"Wi-Fi"`.
* Change to `"Ethernet"` if you are using a wired connection.

```bash
INTERFACE="Wi-Fi"

```

## 🛠 Usage

1. **Make the script executable (first time only):**
```bash
chmod +x secure_tor.sh

```


2. **Turn ON (Secure Mode):**
```bash
sudo ./secure_tor.sh on

```


*Verifies IP, sets proxy, blocks IPv6, and starts the background rotator.*
3. **Turn OFF (Normal Mode):**
```bash
sudo ./secure_tor.sh off

```


*Restores default DNS, re-enables IPv6, stops the rotator, and clears cache.*
