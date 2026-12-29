#!/bin/bash

# ====================================================
#       vPanel Pro CONTROL CENTER v1.0.0
# ====================================================

# --- COLORS & STYLING ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[0;37m'
BOLD='\033[1m'
NC='\033[0m'
GRAY='\033[0;90m'

REPO_URL="https://github.com/froggylive/vpanel-pro-installer.git"
INSTALL_DIR="/opt/vpanel-pro"
INSTALL_PASS="froggylivev1"

show_header() {
    clear
    echo -e "${PURPLE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${PURPLE}║${NC}            ${BOLD}${WHITE}vPanel Pro MANAGEMENT SYSTEM${NC}                 ${PURPLE}║${NC}"
    echo -e "${PURPLE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Current Module: ${YELLOW}$1${NC}"
    echo -e "${PURPLE}────────────────────────────────────────────────────────────${NC}"
    echo ""
}

status_msg() {
    case $1 in
        "OK")   echo -e "  [${GREEN} ✔ ${NC}] $2" ;;
        "ERR")  echo -e "  [${RED} ✘ ${NC}] $2" ;;
        "INFO") echo -e "  [${CYAN} ➜ ${NC}] $2" ;;
        "WAIT") echo -e "  [${YELLOW} ⏳ ${NC}] $2" ;;
    esac
}

pause() {
    echo ""
    read -p "  Press [Enter] to return to main menu..."
}

require_pass() {
    echo ""
    echo -ne "  ${CYAN}Enter install password:${NC} "
    read -s input_pass
    echo ""
    if [ "$input_pass" != "$INSTALL_PASS" ]; then
        status_msg "ERR" "Incorrect password."
        return 1
    fi
    return 0
}

install_vpanel() {
    show_header "vPanel Pro INSTALLATION (v1.0.0)"

    status_msg "INFO" "vPanel Pro v1.0.0 installer"
    echo ""

    if ! require_pass; then
        pause
        return
    fi

    status_msg "WAIT" "Installing required packages (git/curl)..."
    apt-get update -y >/dev/null 2>&1 || true
    apt-get install -y git curl >/dev/null 2>&1 || true

    if [ -d "$INSTALL_DIR/.git" ]; then
        status_msg "INFO" "Existing installation found. Updating..."
        cd "$INSTALL_DIR" || exit 1
        git pull --ff-only || true
    else
        status_msg "WAIT" "Cloning vPanel Pro installer..."
        rm -rf "$INSTALL_DIR"
        git clone "$REPO_URL" "$INSTALL_DIR"
    fi

    cd "$INSTALL_DIR" || exit 1
    status_msg "WAIT" "Launching vPanel Pro installer..."
    echo ""
    INSTALL_PASS="$INSTALL_PASS" bash install.sh
    echo ""
    status_msg "OK" "vPanel Pro installation flow finished."
    pause
}

update_vpanel() {
    show_header "vPanel Pro UPDATE"

    if [ ! -d "$INSTALL_DIR/.git" ]; then
        status_msg "ERR" "vPanel Pro is not installed at $INSTALL_DIR"
        pause
        return
    fi

    if ! require_pass; then
        pause
        return
    fi

    status_msg "WAIT" "Updating vPanel Pro..."
    cd "$INSTALL_DIR" || exit 1
    git pull --ff-only
    npm install --omit=dev >/dev/null 2>&1 || npm install >/dev/null 2>&1 || true
    if command -v pm2 >/dev/null 2>&1; then
        pm2 restart vpanel || pm2 start ecosystem.config.cjs --env production || true
    fi
    status_msg "OK" "Update complete."
    pause
}

status_vpanel() {
    show_header "vPanel Pro STATUS"
    if command -v pm2 >/dev/null 2>&1; then
        pm2 status vpanel || true
    else
        status_msg "ERR" "PM2 not found."
    fi
    echo ""
    if [ -d "$INSTALL_DIR" ]; then
        status_msg "INFO" "Install path: $INSTALL_DIR"
    else
        status_msg "INFO" "Not installed."
    fi
    pause
}

create_admin_user() {
    show_header "CREATE ADMIN USER"

    if [ ! -d "$INSTALL_DIR" ]; then
        status_msg "ERR" "vPanel Pro is not installed at $INSTALL_DIR"
        pause
        return
    fi

    if ! require_pass; then
        pause
        return
    fi

    echo -ne "  ${CYAN}Enter admin username [admin]:${NC} "
    read admin_user
    admin_user=${admin_user:-admin}

    echo -ne "  ${CYAN}Enter admin email [admin@vpanel.local]:${NC} "
    read admin_email
    admin_email=${admin_email:-admin@vpanel.local}

    echo -ne "  ${CYAN}Enter admin password [froggylivev1]:${NC} "
    read -s admin_pass
    echo ""
    admin_pass=${admin_pass:-froggylivev1}

    status_msg "WAIT" "Creating/updating admin user..."
    cd "$INSTALL_DIR" || exit 1

    VP_USER="$admin_user" VP_EMAIL="$admin_email" VP_PASS="$admin_pass" node - <<'NODE'
const { initDb, closeDb } = require('./src/lib/db');
const authService = require('./src/services/authService');
(async () => {
  await initDb();
  const username = process.env.VP_USER;
  const email = process.env.VP_EMAIL;
  const password = process.env.VP_PASS;
  const existing = await authService.findByUsername(username);
  if (existing) {
    await authService.updateUser(existing.id, { password, role: 'admin', root_admin: 1, email, verified: 1, suspended: 0 });
    console.log('UPDATED');
  } else {
    await authService.createUser({ username, email, password, name: username, role: 'admin', verified: true });
    console.log('CREATED');
  }
  await closeDb();
  process.exit(0);
})().catch(e => { console.error(e.message); process.exit(1); });
NODE
    rc=$?
    if [ $rc -eq 0 ]; then
        status_msg "OK" "Admin user ready: ${admin_user}"
        status_msg "INFO" "Email: ${admin_email}"
        status_msg "INFO" "Password: (the one you entered)"
    else
        status_msg "ERR" "Failed to create/update admin user."
    fi
    pause
}

fix_firewall() {
    show_header "FIX FIREWALL / PORTS"
    status_msg "WAIT" "Opening ports 3001/3002..."
    if command -v ufw >/dev/null 2>&1; then
        ufw allow 3001/tcp >/dev/null 2>&1 || true
        ufw allow 3002/tcp >/dev/null 2>&1 || true
        ufw allow 22/tcp >/dev/null 2>&1 || true
        ufw reload >/dev/null 2>&1 || true
        status_msg "OK" "UFW rules applied (3001/3002)."
    fi
    if command -v iptables >/dev/null 2>&1; then
        iptables -C INPUT -p tcp --dport 3001 -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport 3001 -j ACCEPT 2>/dev/null || true
        iptables -C INPUT -p tcp --dport 3002 -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport 3002 -j ACCEPT 2>/dev/null || true
        status_msg "OK" "iptables rules applied (3001/3002)."
    fi
    if command -v firewall-cmd >/dev/null 2>&1; then
        firewall-cmd --permanent --add-port=3001/tcp >/dev/null 2>&1 || true
        firewall-cmd --permanent --add-port=3002/tcp >/dev/null 2>&1 || true
        firewall-cmd --reload >/dev/null 2>&1 || true
        status_msg "OK" "firewalld rules applied (3001/3002)."
    fi
    echo ""
    status_msg "INFO" "Checking panel port..."
    ss -ltnp | grep ':3001' || true
    echo ""
    curl -I http://127.0.0.1:3001 2>/dev/null | head -5 || true
    pause
}

setup_link_tunnel() {
    show_header "SETUP LINK / TUNNEL"

    echo -e "  ${WHITE}1)${NC} Set Panel URL (main panel server)"
    echo -e "  ${WHITE}2)${NC} Setup Cloudflare Tunnel (cloudflared)"
    echo -e "  ${WHITE}3)${NC} Fix Node Agent panel_url (node VPS)"
    echo -e "  ${WHITE}0)${NC} Back"
    echo ""
    echo -ne "  ${CYAN}λ${NC} ${WHITE}Select option:${NC} "
    read opt
    case $opt in
        1)
            if [ ! -d "$INSTALL_DIR" ]; then
                status_msg "ERR" "vPanel Pro is not installed at $INSTALL_DIR"
                pause; return
            fi
            echo -ne "  ${CYAN}Enter panel URL (e.g. https://cloud.wardenhost.net):${NC} "
            read -r panel_url
            panel_url=${panel_url%/}
            if [ -z "$panel_url" ]; then status_msg "ERR" "URL required."; pause; return; fi
            if ! require_pass; then pause; return; fi
            cd "$INSTALL_DIR" || exit 1
            if grep -q '^PANEL_URL=' .env 2>/dev/null; then
                sed -i "s|^PANEL_URL=.*|PANEL_URL=${panel_url}|" .env
            else
                echo "PANEL_URL=${panel_url}" >> .env
            fi
            status_msg "OK" "PANEL_URL set to ${panel_url}"
            if command -v pm2 >/dev/null 2>&1; then
                pm2 restart vpanel --update-env >/dev/null 2>&1 || true
                pm2 save >/dev/null 2>&1 || true
            fi
            status_msg "OK" "Panel restarted. New node commands will use this URL."
            ;;
        2)
            echo -e "  ${GRAY}Cloudflare Tunnel (Zero Trust) setup.${NC}"
            echo -e "  ${GRAY}Create a tunnel in Cloudflare dashboard and copy the install token/command.${NC}"
            echo ""
            echo -ne "  ${CYAN}Paste cloudflared install command or token:${NC} "
            read -r cf_cmd
            if [ -z "$cf_cmd" ]; then status_msg "ERR" "Token/command required."; pause; return; fi
            status_msg "WAIT" "Installing cloudflared (if needed)..."
            if ! command -v cloudflared >/dev/null 2>&1; then
                curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null 2>&1 || true
                echo "deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main" > /etc/apt/sources.list.d/cloudflared.list 2>/dev/null || true
                apt-get update -y >/dev/null 2>&1 || true
                apt-get install -y cloudflared >/dev/null 2>&1 || true
            fi
            if echo "$cf_cmd" | grep -q "cloudflared"; then
                eval "$cf_cmd"
            else
                cloudflared service install "$cf_cmd"
            fi
            systemctl enable --now cloudflared >/dev/null 2>&1 || true
            status_msg "OK" "Cloudflared tunnel setup finished."
            status_msg "INFO" "In Cloudflare, route hostname (e.g. node2.wardenhost.net) to http://localhost:8080"
            ;;
        3)
            local cfg="/etc/warden-node-agent/config.json"
            if [ ! -f "$cfg" ]; then
                status_msg "ERR" "Node agent config not found at $cfg"
                pause; return
            fi
            echo -ne "  ${CYAN}Enter panel URL (e.g. https://cloud.wardenhost.net):${NC} "
            read -r panel_url
            panel_url=${panel_url%/}
            if [ -z "$panel_url" ]; then status_msg "ERR" "URL required."; pause; return; fi
            python3 - <<PY
import json
p='$cfg'
d=json.load(open(p))
d['panel_url']='$panel_url'
open(p,'w').write(json.dumps(d, indent=2))
print('ok')
PY
            systemctl restart warden-node-agent >/dev/null 2>&1 || true
            status_msg "OK" "Node agent panel_url updated and agent restarted."
            ;;
        0) return ;;
        *) status_msg "ERR" "Invalid option." ;;
    esac
    pause
}

change_panel_port() {
    show_header "CHANGE PANEL PORT"

    if [ ! -d "$INSTALL_DIR" ]; then
        status_msg "ERR" "vPanel Pro is not installed at $INSTALL_DIR"
        pause
        return
    fi

    local current_port
    current_port=$(grep -E '^PANEL_PORT=' "$INSTALL_DIR/.env" 2>/dev/null | tail -n1 | cut -d= -f2)
    current_port=${current_port:-3001}
    status_msg "INFO" "Current panel port: ${current_port}"
    echo ""
    echo -ne "  ${CYAN}Enter new panel port [3001]:${NC} "
    read new_port
    new_port=${new_port:-3001}

    if ! [[ "$new_port" =~ ^[0-9]+$ ]] || [ "$new_port" -lt 1 ] || [ "$new_port" -gt 65535 ]; then
        status_msg "ERR" "Invalid port."
        pause
        return
    fi

    if ! require_pass; then
        pause
        return
    fi

    status_msg "WAIT" "Updating .env..."
    cd "$INSTALL_DIR" || exit 1
    if grep -q '^PANEL_PORT=' .env 2>/dev/null; then
        sed -i "s/^PANEL_PORT=.*/PANEL_PORT=${new_port}/" .env
    else
        echo "PANEL_PORT=${new_port}" >> .env
    fi

    local ip
    ip=$(curl -s -4 https://api.ipify.org 2>/dev/null || curl -s -4 https://ifconfig.me 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
    ip=${ip:-localhost}
    if grep -q '^PANEL_URL=' .env 2>/dev/null; then
        sed -i "s|^PANEL_URL=.*|PANEL_URL=http://${ip}:${new_port}|" .env
    else
        echo "PANEL_URL=http://${ip}:${new_port}" >> .env
    fi

    status_msg "WAIT" "Opening firewall port ${new_port}..."
    if command -v ufw >/dev/null 2>&1; then
        ufw allow ${new_port}/tcp >/dev/null 2>&1 || true
        ufw reload >/dev/null 2>&1 || true
    fi
    if command -v iptables >/dev/null 2>&1; then
        iptables -C INPUT -p tcp --dport ${new_port} -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport ${new_port} -j ACCEPT 2>/dev/null || true
    fi
    if command -v firewall-cmd >/dev/null 2>&1; then
        firewall-cmd --permanent --add-port=${new_port}/tcp >/dev/null 2>&1 || true
        firewall-cmd --reload >/dev/null 2>&1 || true
    fi

    status_msg "WAIT" "Restarting vPanel..."
    if command -v pm2 >/dev/null 2>&1; then
        pm2 restart vpanel --update-env >/dev/null 2>&1 || pm2 start ecosystem.config.js --update-env >/dev/null 2>&1 || true
        pm2 save >/dev/null 2>&1 || true
    else
        systemctl restart vpanel >/dev/null 2>&1 || true
    fi

    echo ""
    status_msg "OK" "Panel port changed to ${new_port}"
    status_msg "INFO" "URL: http://${ip}:${new_port}"
    pause
}

add_node() {
    show_header "CREATE NODE (PANEL SERVER)"

    if [ ! -d "$INSTALL_DIR" ]; then
        status_msg "ERR" "vPanel Pro is not installed at $INSTALL_DIR"
        status_msg "INFO" "Use option 'Install Node Agent (Other VPS)' on the node VPS instead."
        pause
        return
    fi

    if ! require_pass; then
        pause
        return
    fi

    echo -ne "  ${CYAN}Node name [Node-2]:${NC} "
    read node_name
    node_name=${node_name:-Node-2}

    echo -ne "  ${CYAN}Node FQDN / IP [${node_name,,}]:${NC} "
    read node_fqdn
    node_fqdn=${node_fqdn:-${node_name,,}.local}

    echo -ne "  ${CYAN}Location [Unknown]:${NC} "
    read node_location
    node_location=${node_location:-Unknown}

    echo -ne "  ${CYAN}Memory MB [0 = auto]:${NC} "
    read node_memory
    node_memory=${node_memory:-0}

    echo -ne "  ${CYAN}Disk GB [0 = auto]:${NC} "
    read node_disk
    node_disk=${node_disk:-0}

    status_msg "WAIT" "Creating node and generating install command..."
    cd "$INSTALL_DIR" || exit 1
    if [ ! -d node_modules/mongodb ]; then
        status_msg "WARN" "Dependencies missing in $INSTALL_DIR, running npm install..."
        npm install --omit=dev >/dev/null 2>&1 || npm install >/dev/null 2>&1 || true
    fi

    out=$(NODE_NAME="$node_name" NODE_FQDN="$node_fqdn" NODE_LOCATION="$node_location" NODE_MEMORY="$node_memory" NODE_DISK="$node_disk" node - <<'NODE'
const { initDb, closeDb } = require('./src/lib/db');
const nodeService = require('./src/services/nodeService');
(async () => {
  await initDb();
  const node = await nodeService.createNode({
    name: process.env.NODE_NAME,
    fqdn: process.env.NODE_FQDN,
    location: process.env.NODE_LOCATION,
    memory: Number(process.env.NODE_MEMORY || 0),
    memory_overallocate: 0,
    disk: Number(process.env.NODE_DISK || 0),
    disk_overallocate: 0,
    daemon_base: '/var/lib/vpanel/volumes',
  });
  const full = await nodeService.getNode(node.id);
  const deploy = nodeService.generateDeployToken(full);
  console.log('NODE_ID=' + full.id);
  console.log('NODE_NAME=' + full.name);
  console.log('CMD=' + deploy.command);
  await closeDb();
  process.exit(0);
})().catch(e => { console.error('ERR=' + e.message); process.exit(1); });
NODE
)
    rc=$?
    if [ $rc -ne 0 ]; then
        echo "$out"
        status_msg "ERR" "Failed to create node."
        pause
        return
    fi

    local node_id node_cmd
    node_id=$(echo "$out" | grep '^NODE_ID=' | tail -n1 | cut -d= -f2-)
    node_cmd=$(echo "$out" | grep '^CMD=' | tail -n1 | cut -d= -f2-)

    echo ""
    status_msg "OK" "Node created (ID: ${node_id}, Name: ${node_name})"
    echo ""
    echo -e "  ${BOLD}${WHITE}Run this command on the OTHER VPS (Ubuntu/Debian) as root:${NC}"
    echo ""
    echo -e "  ${GREEN}${node_cmd}${NC}"
    echo ""
    status_msg "INFO" "After running it, the node will appear online in the panel."
    pause
}

install_node_agent() {
    show_header "INSTALL NODE AGENT (OTHER VPS)"

    echo -e "  ${GRAY}Use this on the VPS you want to add as a node.${NC}"
    echo -e "  ${GRAY}Copy the install command from main vPanel: Nodes > Node > Configuration.${NC}"
    echo ""
    echo -e "  ${WHITE}Paste the full install command below, then press Enter:${NC}"
    echo -e "  ${GRAY}(or just press Enter to fill details manually)${NC}"
    echo ""
    echo -ne "  ${CYAN}Command:${NC} "
    read -r full_cmd

    if [ -n "$full_cmd" ]; then
        status_msg "WAIT" "Running node agent install command..."
        eval "$full_cmd"
        echo ""
        status_msg "OK" "Node agent install command finished."
        pause
        return
    fi

    echo ""
    echo -ne "  ${CYAN}Panel URL (e.g. http://1.2.3.4:3001):${NC} "
    read -r panel_url
    echo -ne "  ${CYAN}Node ID:${NC} "
    read -r node_id
    echo -ne "  ${CYAN}Enroll Token (enroll_...):${NC} "
    read -r enroll_token

    if [ -z "$panel_url" ] || [ -z "$node_id" ] || [ -z "$enroll_token" ]; then
        status_msg "ERR" "Panel URL, Node ID, and Token are required."
        pause
        return
    fi

    panel_url=${panel_url%/}
    status_msg "WAIT" "Installing node agent..."
    curl -fsSL -A "Mozilla/5.0" "${panel_url}/api/agent/install.sh" | sudo bash -s -- --panel "${panel_url}" --node "${node_id}" --token "${enroll_token}"
    echo ""
    status_msg "OK" "Node agent install finished."
    status_msg "INFO" "Check node status in panel: Nodes > ${node_id}"
    pause
}

uninstall_vpanel() {
    show_header "vPanel Pro UNINSTALL"
    echo -e "  ${RED}This will remove vPanel Pro from this server.${NC}"
    echo -ne "  ${YELLOW}Type YES to continue:${NC} "
    read confirm
    if [ "$confirm" != "YES" ]; then
        status_msg "INFO" "Cancelled."
        pause
        return
    fi

    if ! require_pass; then
        pause
        return
    fi

    status_msg "WAIT" "Stopping vPanel service..."
    if command -v pm2 >/dev/null 2>&1; then
        pm2 delete vpanel >/dev/null 2>&1 || true
    fi
    systemctl stop vpanel >/dev/null 2>&1 || true
    systemctl disable vpanel >/dev/null 2>&1 || true

    status_msg "WAIT" "Removing files..."
    rm -rf "$INSTALL_DIR"
    status_msg "OK" "vPanel Pro removed."
    pause
}

while true; do
    show_header "vPanel Pro v1.0.0"
    echo -e "  ${WHITE}1)${NC} Install vPanel Pro"
    echo -e "  ${WHITE}2)${NC} Update vPanel Pro"
    echo -e "  ${WHITE}3)${NC} vPanel Status"
    echo -e "  ${WHITE}4)${NC} Create Admin User"
    echo -e "  ${WHITE}5)${NC} Fix Firewall / Ports"
    echo -e "  ${WHITE}6)${NC} Change Panel Port"
    echo -e "  ${WHITE}7)${NC} Create Node (Panel Server)"
    echo -e "  ${WHITE}8)${NC} Install Node Agent (Other VPS)"
    echo -e "  ${WHITE}9)${NC} Setup Link / Tunnel"
    echo -e "  ${WHITE}10)${NC} Uninstall vPanel Pro"
    echo -e "  ${WHITE}0)${NC} Back"
    echo ""
    echo -ne "  ${CYAN}λ${NC} ${WHITE}Select option:${NC} "
    read opt
    case $opt in
        1) install_vpanel ;;
        2) update_vpanel ;;
        3) status_vpanel ;;
        4) create_admin_user ;;
        5) fix_firewall ;;
        6) change_panel_port ;;
        7) add_node ;;
        8) install_node_agent ;;
        9) setup_link_tunnel ;;
        10) uninstall_vpanel ;;
        0) exit 0 ;;
        *) echo -e "  ${RED}Invalid selection.${NC}"; sleep 1 ;;
    esac
done
