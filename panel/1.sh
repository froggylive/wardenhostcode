#!/bin/bash

# --- CONFIG & SEMA UI COLORS ---
CYAN='\033[38;5;51m'
PURPLE='\033[38;5;141m'
GRAY='\033[38;5;242m'
WHITE='\033[38;5;255m'
GREEN='\033[38;5;82m'
RED='\033[38;5;196m'
GOLD='\033[38;5;220m'
NC='\033[0m'

BASE="https://raw.githubusercontent.com/froggylive/wardenhostcode/refs/heads/main"

# --- HELPER FUNCTIONS ---
pause() {
    echo -e ""
    echo -ne "  ${GRAY}Press any key to return to grid...${NC}"
    read -n 1 -s -r
}

get_metrics() {
    UPT=$(uptime -p | sed 's/up //')
    LOAD=$(uptime | awk -F'load average:' '{ print $2 }' | cut -d, -f1 | xargs)
}

show_header() {
    get_metrics
    clear
    echo -e "${PURPLE}┌──────────────────────────────────────────────────────────┐${NC}"
    echo -e "${PURPLE}│${NC}  ${CYAN}🛰️  WARDENHOST PANEL MANAGER${NC} ${GRAY}v15.0${NC}      ${GRAY}$(date +"%H:%M")${NC}  ${PURPLE}│${NC}"
    echo -e "${PURPLE}└──────────────────────────────────────────────────────────┘${NC}"
    echo -e "  ${CYAN}SYSTEM STATUS${NC}"
    echo -e "  ${GRAY}├─ Uptime :${NC} ${WHITE}$UPT${NC}"
    echo -e "  ${GRAY}└─ Load   :${NC} ${WHITE}$LOAD${NC}"
    echo -e "${GRAY}────────────────────────────────────────────────────────────${NC}"
}

run_remote() {
    local label="$1"
    local path="$2"
    echo -e "  ${CYAN}➜ Executing ${label} routine...${NC}"
    bash <(curl -fsSL "${BASE}/${path}")
    pause
}

# --- OMNI-GRID MENU ---
panel_menu() {
    while true; do
        show_header

        echo -e "  ${GOLD}  AVAILABLE DEPLOYMENTS${NC}"
        echo -e "  ${GRAY}┌──────────────────────────┬──────────────────────────┐${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[1]${NC} Pterodactyl          ${GRAY}│${NC} ${PURPLE}[7]${NC}  Pteroca              ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[2]${NC} Reviactyl            ${GRAY}│${NC} ${PURPLE}[8]${NC}  WHMCS                ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[3]${NC} Jexactyl             ${GRAY}│${NC} ${PURPLE}[9]${NC}  Mythical             ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[4]${NC} Convoy               ${GRAY}│${NC} ${PURPLE}[10]${NC} Panel Tools          ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[5]${NC} Paymenter            ${GRAY}│${NC} ${PURPLE}[11]${NC} Pterodactyl (Old)    ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${PURPLE}[6]${NC} cPanel Tools         ${GRAY}│${NC} ${PURPLE}[12]${NC} vPanel Pro (v1.0.0)  ${GRAY}│${NC}"
        echo -e "  ${GRAY}│${NC} ${RED}[0]${NC} Exit                 ${GRAY}│${NC}                          ${GRAY}│${NC}"
        echo -e "  ${GRAY}└──────────────────────────┴──────────────────────────┘${NC}"
        echo ""
        echo -ne "  ${CYAN}λ${NC} ${WHITE}Select Module [0-12]:${NC} "
        read p

        case $p in
            1)  run_remote "Pterodactyl" "panel/pterodactyl/run.sh" ;;
            2)  run_remote "Reviactyl" "panel/reviactyl/run.sh" ;;
            3)  run_remote "Jexactyl" "panel/Jexactyl/install.sh" ;;
            4)  run_remote "Convoy" "panel/Convoy/install.sh" ;;
            5)  run_remote "Paymenter" "panel/paymenter/run.sh" ;;
            6)  run_remote "cPanel Tools" "Extras/cpanel.sh" ;;
            7)  run_remote "Pteroca" "panel/pteroca/install.sh" ;;
            8)  run_remote "WHMCS" "panel/whmc/install.sh" ;;
            9)  run_remote "Mythical" "panel/mythical/run.sh" ;;
            10) run_remote "Panel Tools" "panel/pterodactyl/run1.sh" ;;
            11) run_remote "Pterodactyl (Old)" "panel/pterodactyl/installex.sh" ;;
            12) run_remote "vPanel Pro" "panel/vpanel/run.sh" ;;
            0)  echo -e "\n  ${RED}Shutting down Uplink. Goodbye!${NC}"
                exit 0 ;;
            *)  echo -e "  ${RED}Invalid selection.${NC}"
                sleep 1 ;;
        esac
    done
}

panel_menu
