# Setup Instructions

## First Time Setup

1. Clone atau copy folder ke server:
```bash
git clone https://github.com/YOUR_USERNAME/acl_manager.git
cd acl_manager
chmod +x mqtt-manage.sh
```

2. Test di dev environment (dengan env variable custom):
```bash
# Create test files
mkdir -p ./test_data
touch ./test_data/passwd ./test_data/acl

# Run script dengan test files
MQTT_PASSWD_FILE=./test_data/passwd \
MQTT_ACL_FILE=./test_data/acl \
./mqtt-manage.sh list
```

3. Deploy ke production:
```bash
sudo cp mqtt-manage.sh /usr/local/bin/mqtt-manage
sudo chmod +x /usr/local/bin/mqtt-manage
```

Sekarang bisa jalanin dari mana aja:
```bash
mqtt-manage add-user newuser pass123
mqtt-manage list
```

## Troubleshooting

### Script needs sudo tapi gue nggak mau ketik password
Setup sudoers:
```bash
sudo visudo
# Add line:
# username ALL=(ALL) NOPASSWD: /usr/local/bin/mqtt-manage, /bin/kill, /bin/sed, /usr/bin/mosquitto_passwd, /bin/systemctl
```

### Mosquitto tidak reload otomatis
1. Cek PID file exist:
```bash
ls -la /var/run/mosquitto/mosquitto.pid
```

2. Kalau custom path, set env variable:
```bash
export MOSQUITTO_PID_FILE=/custom/path/mosquitto.pid
mqtt-manage reload
```

3. Kalau tetap error, gunakan `systemctl reload`:
```bash
sudo systemctl reload mosquitto
```

### ACL rules tidak aktif
- Pastikan `acl_file /etc/mosquitto/acl` uncommented di `/etc/mosquitto/mosquitto.conf`
- Cek syntax ACL file: `sudo mosquitto -c /etc/mosquitto/mosquitto.conf -t`
