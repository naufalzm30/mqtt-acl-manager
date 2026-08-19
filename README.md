# Mosquitto ACL Manager

A simple, universal Bash wrapper for managing users and ACL rules on a Mosquitto MQTT broker — featuring an interactive menu and zero downtime reloads.

---

## Why?

Managing Mosquitto users manually via `mosquitto_passwd` and editing ACL files by hand gets tedious fast. This script wraps those operations into a clean, guided interface while still supporting CLI mode for scripting and automation.

---

## Features

- 🧭 **Interactive menu** — form-style prompts with masked password input
- ⚡ **CLI mode** — pass arguments directly for automation/scripting
- 🔄 **Zero-downtime reload** — sends `SIGHUP` to Mosquitto (no connection drops)
- 🧹 **User cleanup** — deleting a user also wipes their ACL entries
- ⚙️ **Universal paths** — all file paths configurable via environment variables
- ✅ **Destructive action confirmation** — prompts before delete operations

---

## Quick Start

```bash
git clone https://github.com/YOUR_USERNAME/mqtt-acl-manager.git
cd mqtt-acl-manager
chmod +x mqtt-manage.sh

# Interactive mode (recommended)
sudo ./mqtt-manage.sh

# OR: CLI mode
sudo ./mqtt-manage.sh add-user mydevice secretpass
sudo ./mqtt-manage.sh add-acl mydevice "sensor/#" readwrite
```

---

## Interactive Menu

Run without arguments to launch the interactive menu:

```
=== Mosquitto ACL Manager ===
1) Add User
2) Delete User
3) Add ACL
4) Delete ACL
5) List All
6) Reload Mosquitto
7) Exit

Pilih menu (1-7): _
```

---

## CLI Mode Reference

```bash
# Add or update a user
sudo ./mqtt-manage.sh add-user <username> <password>

# Delete a user (also removes their ACL entries)
sudo ./mqtt-manage.sh del-user <username>

# Add ACL rule (perm: read | write | readwrite)
sudo ./mqtt-manage.sh add-acl <username> <topic> <perm>

# Remove all ACL rules for a user
sudo ./mqtt-manage.sh del-acl <username>

# List all users and ACL rules
sudo ./mqtt-manage.sh list

# Manually reload Mosquitto
sudo ./mqtt-manage.sh reload
```

### Examples

```bash
# Read-only client for a specific topic
sudo ./mqtt-manage.sh add-user sensor_client s3cretpass
sudo ./mqtt-manage.sh add-acl sensor_client "sensor/temperature" read

# Full access client
sudo ./mqtt-manage.sh add-user backend_svc anotherpass
sudo ./mqtt-manage.sh add-acl backend_svc "#" readwrite

# Remove a device
sudo ./mqtt-manage.sh del-user sensor_client
```

---

## Configuration

Default paths can be overridden via environment variables:

```bash
MQTT_PASSWD_FILE=/custom/path/passwd \
MQTT_ACL_FILE=/custom/path/acl \
MOSQUITTO_PID_FILE=/custom/path/mosquitto.pid \
sudo ./mqtt-manage.sh list
```

| Variable | Default |
|---|---|
| `MQTT_PASSWD_FILE` | `/etc/mosquitto/passwd` |
| `MQTT_ACL_FILE` | `/etc/mosquitto/acl` |
| `MOSQUITTO_PID_FILE` | `/var/run/mosquitto/mosquitto.pid` |

---

## Reload Mechanism

The script sends `SIGHUP` to the Mosquitto process via its PID file. Mosquitto re-reads its configuration **without disconnecting active clients**.

Falls back to `systemctl reload mosquitto` if the PID file is not found.

---

## Requirements

- Mosquitto installed (`mosquitto_passwd` available in `$PATH`)
- `sudo` access to edit `/etc/mosquitto/` files

---

## See Also

- [SETUP.md](SETUP.md) — installation, sudoers config, and troubleshooting
- [RELEASES.md](RELEASES.md) — version history

---

## License

MIT — free to use, modify, and distribute.
