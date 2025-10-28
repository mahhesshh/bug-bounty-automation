#!/bin/bash

DOMAIN=$1
COMPANY_NAME=$(echo $DOMAIN | sed 's/\./-/g')
REPORT_BASE="/app/reports"
COMPANY_DIR="$REPORT_BASE/$COMPANY_NAME"
VULN_DIR="$COMPANY_DIR/vulnerabilities"
SUBDOMAIN_DIR="$COMPANY_DIR/subdomains"
LIVE_SUBDOMAINS="$SUBDOMAIN_DIR/live_subdomains.txt"

echo "[+] Starting Nuclei scan for: $DOMAIN"
echo "[+] Vulnerability reports: $VULN_DIR"

mkdir -p $VULN_DIR

if [ ! -f "$LIVE_SUBDOMAINS" ]; then
    echo "[-] No live subdomains found. Running recon first..."
    /app/scripts/recon.sh $DOMAIN
fi

echo "[+] Updating Nuclei templates..."
nuclei -update-templates -silent

echo "[+] Running Nuclei scan (Critical/High)..."
nuclei -l $LIVE_SUBDOMAINS -t /root/nuclei-templates/ \
    -severity critical,high -json -o $VULN_DIR/nuclei_critical_high.json -silent

echo "[+] Running Nuclei scan (Medium)..."
nuclei -l $LIVE_SUBDOMAINS -t /root/nuclei-templates/ \
    -severity medium -json -o $VULN_DIR/nuclei_medium.json -silent

echo "[+] Running Nuclei scan (Low)..."
nuclei -l $LIVE_SUBDOMAINS -t /root/nuclei-templates/ \
    -severity low -json -o $VULN_DIR/nuclei_low.json -silent

echo "[+] Running Nuclei scan (Info)..."
nuclei -l $LIVE_SUBDOMAINS -t /root/nuclei-templates/ \
    -severity info -json -o $VULN_DIR/nuclei_info.json -silent

cat $VULN_DIR/nuclei_*.json > $VULN_DIR/nuclei_all.json 2>/dev/null

echo "[+] Creating readable reports..."
jq -r '["Template", "Severity", "Host", "Matched"], (.[] | [.template, .info.severity, .host, .matched]) | @tsv' $VULN_DIR/nuclei_critical_high.json 2>/dev/null > $VULN_DIR/critical_high_findings.tsv
jq -r '["Template", "Severity", "Host", "Matched"], (.[] | [.template, .info.severity, .host, .matched]) | @tsv' $VULN_DIR/nuclei_medium.json 2>/dev/null > $VULN_DIR/medium_findings.tsv

CRITICAL_HIGH_COUNT=$(jq length $VULN_DIR/nuclei_critical_high.json 2>/dev/null || echo 0)
MEDIUM_COUNT=$(jq length $VULN_DIR/nuclei_medium.json 2>/dev/null || echo 0)
LOW_COUNT=$(jq length $VULN_DIR/nuclei_low.json 2>/dev/null || echo 0)
INFO_COUNT=$(jq length $VULN_DIR/nuclei_info.json 2>/dev/null || echo 0)

echo "Vulnerability Scan Report for $DOMAIN" > $VULN_DIR/vuln_summary.txt
echo "=====================================" >> $VULN_DIR/vuln_summary.txt
echo "Scan Date: $(date)" >> $VULN_DIR/vuln_summary.txt
echo "Critical/High Findings: $CRITICAL_HIGH_COUNT" >> $VULN_DIR/vuln_summary.txt
echo "Medium Findings: $MEDIUM_COUNT" >> $VULN_DIR/vuln_summary.txt
echo "Low Findings: $LOW_COUNT" >> $VULN_DIR/vuln_summary.txt
echo "Info Findings: $INFO_COUNT" >> $VULN_DIR/vuln_summary.txt
echo "" >> $VULN_DIR/vuln_summary.txt
echo "Total Vulnerabilities: $((CRITICAL_HIGH_COUNT + MEDIUM_COUNT + LOW_COUNT + INFO_COUNT))" >> $VULN_DIR/vuln_summary.txt

echo "[+] Nuclei scan completed!"
echo "[+] Critical/High findings: $CRITICAL_HIGH_COUNT"
echo "[+] Medium findings: $MEDIUM_COUNT"
echo "[+] Low findings: $LOW_COUNT"
echo "[+] Info findings: $INFO_COUNT"
echo "[+] All vulnerability reports saved to: $VULN_DIR"
