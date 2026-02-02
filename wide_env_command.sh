#!/usr/bin/env bash

# Fixed output file
OUTPUT_FILE="/tmp/hosts"
# Default input file
PC_LIST_FILE="pc_list.txt"
# Variable for direct server string
SERVERS_ARG=""

# Show usage
if [[ $# -eq 0 ]]; then
    cat <<EOF

Usage: ./wide_env_command.sh [options]

Options:
  -u | --user       : Prism username
  -p | --password   : Prism password
  -c | --command    : Command to execute
  -i | --identity   : Optional SSH identity file
  -s | --servers    : Comma-separated list of PC FQDNs (Overrides -l if both provided)
  -l | --list       : Path to PC list file (Low Priority. Default: pc_list.txt)

Example (Direct List):
./wide_env_command.sh -u api_user -p api_password -s "pc1-mars.spacex.nasa.com,pc2-venus.spacex.nasa.com" -c "uptime"

Example (From File):
./wide_env_command.sh -u api_user -p api_password -l pc_list.txt -c "df -h"

EOF
    exit 0
fi

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--user) USER="$2"; shift 2 ;;
        -p|--password) PASS="$2"; shift 2 ;;
        -c|--command) CMD="$2"; shift 2 ;;
        -i|--identity) IDENTITY_FILE="$2"; shift 2 ;;
        -s|--servers) SERVERS_ARG="$2"; shift 2 ;;
        -l|--list) PC_LIST_FILE="$2"; shift 2 ;;
        *) echo "Unknown argument: $1"; exit 1 ;;
    esac
done

# Interactively ask for missing required fields
[[ -z "$USER" ]] && read -p "Username: " USER
[[ -z "$CMD" ]] && read -p "Command to execute: " CMD
if [[ -z "$PASS" ]]; then
    read -s -p "Password: " PASS
    echo ""
fi

# --- PRIORITY LOGIC: Define the PRISM_CENTRALS array ---
PRISM_CENTRALS=()

if [[ -n "$SERVERS_ARG" ]]; then
    echo "Using servers provided via command line argument..."
    # Split comma-separated string into array
    IFS=',' read -ra PRISM_CENTRALS <<< "$SERVERS_ARG"
else
    if [[ -f "$PC_LIST_FILE" ]]; then
        echo "Using servers from file: $PC_LIST_FILE"
        PRISM_CENTRALS=()
        while IFS= read -r line || [[ -n "$line" ]]; do
            # strip trailing CR if present
            line="${line%$'\r'}"
            # skip comments and empty lines
            case "$line" in
                ''|\#*) continue ;;
            esac
            PRISM_CENTRALS+=("$line")
        done < "$PC_LIST_FILE"
    else
        echo "Error: No servers provided via -s and list file '$PC_LIST_FILE' not found!"
        exit 1
    fi
fi

if [[ ${#PRISM_CENTRALS[@]} -eq 0 ]]; then
    echo "Error: No Prism Central addresses found to process."
    exit 1
fi
# ------------------------------------------------------

# Clear previous output
> "$OUTPUT_FILE"
TOTAL_CVMS=0

for PC in "${PRISM_CENTRALS[@]}"; do
    # Remove whitespace and carriage returns
    PC=$(echo "$PC" | xargs | tr -d '\r')
    
    echo "### Fetching clusters from: $PC"

    RESPONSE=$(curl -su "$USER:$PASS" -X GET \
      "https://${PC}:9440/api/clustermgmt/v4.1/config/clusters" \
      -H 'accept: application/json' \
      -H 'Content-Type: application/json' \
      -H 'X-Nutanix-Client-Type: ui')

    # Quick validation of response
    if [[ $(echo "$RESPONSE" | jq -r '.data') == "null" ]]; then
        echo "Error: Failed to get data from $PC"
        continue
    fi

    CLUSTER_COUNT=$(echo "$RESPONSE" | jq '.data | length')
    PC_NODE_COUNT=0

    for (( i=0; i<CLUSTER_COUNT; i++ )); do
        NODE_COUNT=$(echo "$RESPONSE" | jq ".data[$i].nodes.nodeList | length")
        PC_NODE_COUNT=$((PC_NODE_COUNT + NODE_COUNT))
        echo "$RESPONSE" | jq -r ".data[$i].nodes.nodeList[] | .controllerVmIp.ipv4.value" >> "$OUTPUT_FILE"
    done

    TOTAL_CVMS=$((TOTAL_CVMS + PC_NODE_COUNT))
    echo "Found $PC_NODE_COUNT CVMs on $PC"
    echo ""
done

echo "Total CVMs(incl. PCVMs) across all Prism Centrals: $TOTAL_CVMS"
echo "CVM IPs written to: $OUTPUT_FILE"
echo ""
read -p "Press ENTER to continue to the WARNING screen…"

clear
echo "----------------------------------------------------------------------"
echo "WARNING: Running '$CMD' on $TOTAL_CVMS CVMs. Any mistakes could be catastrophic and end your career!"
echo "TIP: multiple CTRL + C will be able to stop the execution any time."
echo "----------------------------------------------------------------------"
read -p "Type YES (capitalized) to confirm execution: " CONFIRM

if [[ "$CONFIRM" != "YES" ]]; then
    echo "Aborting."
    exit 1
fi

for IP in $(cat "$OUTPUT_FILE" | tr -d '\r' | grep -v '^$'); do
    echo "Executing '$CMD' on $IP"
    if [[ -n "$IDENTITY_FILE" ]]; then
        ssh -i "$IDENTITY_FILE" -o StrictHostKeyChecking=no nutanix@"$IP" "$CMD"
    else
        ssh -o StrictHostKeyChecking=no nutanix@"$IP" "$CMD"
    fi
done