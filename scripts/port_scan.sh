#!/bin/bash

DOMAIN=$1
COMPANY_NAME=$(echo $DOMAIN | sed 's/\./-/g')
REPORT_BASE="/app/reports"
COMPANY_DIR="$REPORT_BASE/$COMPANY_NAME"
PORT_DIR="$COMPANY_DIR/ports"
SUBDOMAIN_DIR="$COMPANY_DIR/subdomains"
SUBDOMAINS_FILE="$SUBDOMAIN_DIR/all_subdomains.txt"

echo "[+] Starting port scan for: $DOMAIN"
echo "[+] Port reports: $PORT_DIR"

# Create ports directory
mkdir -p $PORT_DIR

if [ ! -f "$SUBDOMAINS_FILE" ]; then
    echo "[-] No subdomains found. Running recon first..."
    /app/scripts/recon.sh $DOMAIN
fi

# Scan top ports for first 20 subdomains
echo "[+] Scanning top ports for subdomains..."
head -20 $SUBDOMAINS_FILE | naabu -top-ports 100 -silent > $PORT_DIR/subdomain_ports.txt

# Detailed scan for main domain
echo "[+] Detailed scan for main domain..."
naabu -host $DOMAIN -p - -silent > $PORT_DIR/main_domain_ports.txt

# Scan common web ports for all live subdomains
echo "[+] Scanning web ports..."
if [ -f "$SUBDOMAIN_DIR/live_subdomains.txt" ]; then
    naabu -l $SUBDOMAIN_DIR/live_subdomains.txt -p 80,443,8080,8443,3000,5000,8000,8008 -silent > $PORT_DIR/web_ports.txt
fi

# Create port scan summary
TOTAL_PORTS=$(cat $PORT_DIR/subdomain_ports.txt $PORT_DIR/main_domain_ports.txt $PORT_DIR/web_ports.txt 2>/dev/null | sort -u | wc -l)

echo "Port Scan Report for $DOMAIN" > $PORT_DIR/port_summary.txt
echo "=============================" >> $PORT_DIR/port_summary.txt
echo "Scan Date: $(date)" >> $PORT_DIR/port_summary.txt
echo "Total Open Ports Found: $TOTAL_PORTS" >> $PORT_DIR/port_summary.txt
echo "" >> $PORT_DIR/port_summary.txt
echo "Main Domain Ports:" >> $PORT_DIR/port_summary.txt
cat $PORT_DIR/main_domain_ports.txt >> $PORT_DIR/port_summary.txt 2>/dev/null
echo "" >> $PORT_DIR/port_summary.txt
echo "Subdomain Ports:" >> $PORT_DIR/port_summary.txt
cat $PORT_DIR/subdomain_ports.txt >> $PORT_DIR/port_summary.txt 2>/dev/null

echo "[+] Port scan completed!"
echo "[+] Open ports found: $TOTAL_PORTS"
echo "[+] All port reports saved to: $PORT_DIR"