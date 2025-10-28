#!/bin/bash

DOMAIN=$1
COMPANY_NAME=$(echo $DOMAIN | sed 's/\./-/g')  # Convert domain to folder name
REPORT_BASE="/app/reports"
COMPANY_DIR="$REPORT_BASE/$COMPANY_NAME"
SUBDOMAIN_DIR="$COMPANY_DIR/subdomains"
SCAN_DIR="$COMPANY_DIR/scans"

# Create directory structure
mkdir -p $SUBDOMAIN_DIR $SCAN_DIR

echo "[+] Starting reconnaissance for: $DOMAIN"
echo "[+] Company folder: $COMPANY_DIR"

# Subdomain discovery
echo "[+] Running Subfinder..."
subfinder -d $DOMAIN -silent > $SUBDOMAIN_DIR/subfinder.txt

echo "[+] Running Amass (passive)..."
amass enum -passive -d $DOMAIN -o $SUBDOMAIN_DIR/amass.txt

echo "[+] Running AssetFinder..."
assetfinder --subs-only $DOMAIN > $SUBDOMAIN_DIR/assetfinder.txt 2>/dev/null

# Combine and sort subdomains
cat $SUBDOMAIN_DIR/subfinder.txt $SUBDOMAIN_DIR/amass.txt $SUBDOMAIN_DIR/assetfinder.txt | sort -u > $SUBDOMAIN_DIR/all_subdomains.txt

# DNS resolution
echo "[+] Resolving subdomains..."
cat $SUBDOMAIN_DIR/all_subdomains.txt | httpx -silent > $SUBDOMAIN_DIR/live_subdomains.txt

# Basic domain info
echo "[+] Gathering domain information..."
whois $DOMAIN > $SCAN_DIR/whois.txt 2>/dev/null

# Create a summary file
echo "Reconnaissance Report for $DOMAIN" > $COMPANY_DIR/recon_summary.txt
echo "=================================" >> $COMPANY_DIR/recon_summary.txt
echo "Scan Date: $(date)" >> $COMPANY_DIR/recon_summary.txt
echo "Total Subdomains: $(cat $SUBDOMAIN_DIR/all_subdomains.txt | wc -l)" >> $COMPANY_DIR/recon_summary.txt
echo "Live Subdomains: $(cat $SUBDOMAIN_DIR/live_subdomains.txt | wc -l)" >> $COMPANY_DIR/recon_summary.txt
echo "" >> $COMPANY_DIR/recon_summary.txt
echo "Top 10 Subdomains:" >> $COMPANY_DIR/recon_summary.txt
head -10 $SUBDOMAIN_DIR/live_subdomains.txt >> $COMPANY_DIR/recon_summary.txt

echo "[+] Reconnaissance completed!"
echo "[+] Subdomains found: $(cat $SUBDOMAIN_DIR/all_subdomains.txt | wc -l)"
echo "[+] Live subdomains: $(cat $SUBDOMAIN_DIR/live_subdomains.txt | wc -l)"
echo "[+] All files saved to: $COMPANY_DIR"