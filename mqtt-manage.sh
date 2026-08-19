#!/bin/bash

# Mosquitto User & ACL Manager
# A universal wrapper for mosquitto_passwd and ACL management

# --- Default Configuration ---
# These can be overridden by environment variables
MQTT_PASSWD_FILE="${MQTT_PASSWD_FILE:-/etc/mosquitto/passwd}"
MQTT_ACL_FILE="${MQTT_ACL_FILE:-/etc/mosquitto/acl}"
MOSQUITTO_PID_FILE="${MOSQUITTO_PID_FILE:-/var/run/mosquitto/mosquitto.pid}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_err() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    echo "Usage: $0 [command] [args]"
    echo ""
    echo "Commands:"
    echo "  add-user <username> <password>   Add or update a user"
    echo "  del-user <username>             Remove a user from passwd file"
    echo "  add-acl  <username> <topic> <perm> Add ACL rule (perm: read|write|readwrite)"
    echo "  del-acl  <username>             Remove all ACL rules for a user"
    echo "  list                            List all users and their ACLs"
    echo "  reload                          Reload Mosquitto config (SIGHUP)"
    echo ""
    echo "Environment Variables:"
    echo "  MQTT_PASSWD_FILE  Path to passwd file (default: $MQTT_PASSWD_FILE)"
    echo "  MQTT_ACL_FILE     Path to acl file (default: $MQTT_ACL_FILE)"
    echo "  MOSQUITTO_PID_FILE Path to pid file (default: $MOSQUITTO_PID_FILE)"
    echo ""
    exit 1
}

reload_mosquitto() {
    log_info "Reloading Mosquitto configuration..."
    if [ -f "$MOSQUITTO_PID_FILE" ]; then
        sudo kill -HUP $(cat "$MOSQUITTO_PID_FILE")
        log_info "SIGHUP sent to Mosquitto."
    else
        log_warn "PID file not found. Trying 'systemctl reload mosquitto'..."
        sudo systemctl reload mosquitto 2>/dev/null || log_err "Failed to reload Mosquitto."
    fi
}

add_user() {
    local user=$1
    local pass=$2
    if [ -z "$user" ] || [ -z "$pass" ]; then usage; fi

    log_info "Adding user '$user'..."
    # -b for batch mode (takes password as arg)
    sudo mosquitto_passwd -b "$MQTT_PASSWD_FILE" "$user" "$pass"
    if [ $? -eq 0 ]; then
        log_info "User '$user' added successfully."
        reload_mosquitto
    else
        log_err "Failed to add user."
    fi
}

del_user() {
    local user=$1
    if [ -z "$user" ]; then usage; fi

    log_info "Removing user '$user'..."
    sudo sed -i "/^$user:/d" "$MQTT_PASSWD_FILE"
    # Also remove their ACLs
    del_acl "$user"
    log_info "User '$user' and their ACLs removed."
    reload_mosquitto
}

add_acl() {
    local user=$1
    local topic=$2
    local perm=$3
    if [ -z "$user" ] || [ -z "$topic" ] || [ -z "$perm" ]; then usage; fi

    # Normalize permission
    case "$perm" in
        readwrite)
            local r="topic read $topic"
            local w="topic write $topic"
            ;;
        read)
            local r="topic read $topic"
            local w=""
            ;;
        write)
            local r=""
            local w="topic write $topic"
            ;;
        *)
            log_err "Invalid permission. Use: read, write, or readwrite"
            exit 1
            ;;
    esac

    # Check if user block already exists in ACL file
    if grep -q "^user $user$" "$MQTT_ACL_FILE"; then
        log_info "User block exists. Appending rules..."
        # Find line number of 'user <username>'
        local line_num=$(grep -n "^user $user$" "$MQTT_ACL_FILE" | cut -d: -f1)
        if [ -n "$r" ]; then
            sudo sed -i "${line_num}a $r" "$MQTT_ACL_FILE"
            ((line_num++))
        fi
        if [ -n "$w" ]; then
            sudo sed -i "${line_num}a $w" "$MQTT_ACL_FILE"
        fi
    else
        log_info "Creating new user block for '$user'..."
        {
            echo ""
            echo "user $user"
            [ -n "$r" ] && echo "$r"
            [ -n "$w" ] && echo "$w"
        } | sudo tee -a "$MQTT_ACL_FILE" > /dev/null
    fi

    log_info "ACL updated for '$user'."
    reload_mosquitto
}

del_acl() {
    local user=$1
    if [ -z "$user" ]; then usage; fi

    log_info "Removing ACLs for '$user'..."
    # Use awk to delete from 'user <username>' until the next 'user ' or EOF
    sudo awk -v user="user $user" '
        $0 == user { skip=1; next }
        skip && $1 == "user" { skip=0 }
        !skip { print }
    ' "$MQTT_ACL_FILE" | sudo tee "$MQTT_ACL_FILE.tmp" > /dev/null
    sudo mv "$MQTT_ACL_FILE.tmp" "$MQTT_ACL_FILE"
    
    log_info "ACLs for '$user' removed."
    reload_mosquitto
}

list_all() {
    echo -e "${YELLOW}--- Mosquitto Users ---${NC}"
    sudo cut -d: -f1 "$MQTT_PASSWD_FILE"
    echo ""
    echo -e "${YELLOW}--- Mosquitto ACLs ---${NC}"
    sudo cat "$MQTT_ACL_FILE"
}

# --- Interactive Menu ---
show_menu() {
    echo ""
    echo -e "${YELLOW}=== Mosquitto ACL Manager ===${NC}"
    echo "1) Add User"
    echo "2) Delete User"
    echo "3) Add ACL"
    echo "4) Delete ACL"
    echo "5) List All"
    echo "6) Reload Mosquitto"
    echo "7) Exit"
    echo ""
}

interactive_mode() {
    while true; do
        show_menu
        read -p "Pilih menu (1-7): " choice
        
        case $choice in
            1)
                read -p "Username: " username
                read -sp "Password: " password
                echo ""
                [ -z "$username" ] || [ -z "$password" ] && log_err "Username/password tidak boleh kosong." || add_user "$username" "$password"
                ;;
            2)
                read -p "Username: " username
                [ -z "$username" ] && log_err "Username tidak boleh kosong." || (read -p "Yakin hapus '$username'? (y/N): " confirm && [ "$confirm" = "y" ] && del_user "$username" || log_warn "Dibatalkan.")
                ;;
            3)
                read -p "Username: " username
                read -p "Topic (cth: sensor/#): " topic
                echo "Izin: read | write | readwrite"
                read -p "Pilih: " perm
                [ -z "$username" ] || [ -z "$topic" ] || [ -z "$perm" ] && log_err "Field tidak boleh kosong." || add_acl "$username" "$topic" "$perm"
                ;;
            4)
                read -p "Username: " username
                [ -z "$username" ] && log_err "Username tidak boleh kosong." || (read -p "Yakin hapus ACL untuk '$username'? (y/N): " confirm && [ "$confirm" = "y" ] && del_acl "$username" || log_warn "Dibatalkan.")
                ;;
            5)
                list_all
                ;;
            6)
                reload_mosquitto
                ;;
            7)
                log_info "Keluar."
                exit 0
                ;;
            *)
                log_err "Pilihan tidak valid."
                ;;
        esac
        
        read -p "Tekan Enter buat lanjut..."
    done
}

# --- Main Logic ---
if [ $# -eq 0 ]; then
    # No args = interactive mode
    interactive_mode
else
    # With args = CLI mode
    case "$1" in
        add-user) add_user "$2" "$3" ;;
        del-user) del_user "$2" ;;
        add-acl)  add_acl "$2" "$3" "$4" ;;
        del-acl)  del_acl "$2" ;;
        list)     list_all ;;
        reload)   reload_mosquitto ;;
        *)        usage ;;
    esac
fi
