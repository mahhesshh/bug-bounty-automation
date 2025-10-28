#!/bin/bash

DOMAIN=$1
COMPANY_NAME=$(echo $DOMAIN | sed 's/\./-/g')
REPORT_BASE="/app/reports"
COMPANY_DIR="$REPORT_BASE/$COMPANY_NAME"
START_TIME=$(date +%s)

echo "=========================================="
echo "🚀 Starting Full Security Scan for: $DOMAIN"
echo "=========================================="
echo "[+] Company folder: $COMPANY_DIR"
echo "[+] Scan started at: $(date)"

# Create main company directory
mkdir -p $COMPANY_DIR

# Create scan log
SCAN_LOG="$COMPANY_DIR/scan.log"
echo "Full Security Scan for: $DOMAIN" > $SCAN_LOG
echo "Started at: $(date)" >> $SCAN_LOG
echo "Company Directory: $COMPANY_DIR" >> $SCAN_LOG
echo "==========================================" >> $SCAN_LOG

# Run all scans
echo "[1/4] 🔍 Running reconnaissance..." | tee -a $SCAN_LOG
/app/scripts/recon.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[2/4] 🔓 Running port scan..." | tee -a $SCAN_LOG
/app/scripts/port_scan.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[3/4] 📡 Running vulnerability scan..." | tee -a $SCAN_LOG
/app/scripts/nuclei_scan.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[4/4] 📊 Generating final report..." | tee -a $SCAN_LOG

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# Final counts
SUBDOMAINS_COUNT=$(cat $COMPANY_DIR/subdomains/all_subdomains.txt 2>/dev/null | wc -l || echo 0)
LIVE_SUBDOMAINS_COUNT=$(cat $COMPANY_DIR/subdomains/live_subdomains.txt 2>/dev/null | wc -l || echo 0)
PORTS_COUNT=$(cat $COMPANY_DIR/ports/subdomain_ports.txt $COMPANY_DIR/ports/main_domain_ports.txt $COMPANY_DIR/ports/web_ports.txt 2>/dev/null | sort -u | wc -l || echo 0)

# Count vulnerabilities
CRITICAL_HIGH_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_critical_high.json 2>/dev/null || echo 0)
MEDIUM_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_medium.json 2>/dev/null || echo 0)
LOW_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_low.json 2>/dev/null || echo 0)
INFO_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_info.json 2>/dev/null || echo 0)
TOTAL_VULNS=$((CRITICAL_HIGH_COUNT + MEDIUM_COUNT + LOW_COUNT + INFO_COUNT))

# Generate comprehensive final report
echo "FINAL SECURITY SCAN REPORT" > $COMPANY_DIR/final_report.txt
echo "==========================" >> $COMPANY_DIR/final_report.txt
echo "Domain: $DOMAIN" >> $COMPANY_DIR/final_report.txt
echo "Company: $COMPANY_NAME" >> $COMPANY_DIR/final_report.txt
echo "Scan Date: $(date)" >> $COMPANY_DIR/final_report.txt
echo "Duration: $DURATION seconds" >> $COMPANY_DIR/final_report.txt
echo "" >> $COMPANY_DIR/final_report.txt
echo "📊 SCAN SUMMARY" >> $COMPANY_DIR/final_report.txt
echo "===============" >> $COMPANY_DIR/final_report.txt
echo "• Subdomains Discovered: $SUBDOMAINS_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Live Subdomains: $LIVE_SUBDOMAINS_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Open Ports Found: $PORTS_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Total Vulnerabilities: $TOTAL_VULNS" >> $COMPANY_DIR/final_report.txt
echo "" >> $COMPANY_DIR/final_report.txt
echo "🚨 VULNERABILITY BREAKDOWN" >> $COMPANY_DIR/final_report.txt
echo "=========================" >> $COMPANY_DIR/final_report.txt
echo "• Critical/High: $CRITICAL_HIGH_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Medium: $MEDIUM_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Low: $LOW_COUNT" >> $COMPANY_DIR/final_report.txt
echo "• Informational: $INFO_COUNT" >> $COMPANY_DIR/final_report.txt
echo "" >> $COMPANY_DIR/final_report.txt
echo "📁 REPORT STRUCTURE" >> $COMPANY_DIR/final_report.txt
echo "===================" >> $COMPANY_DIR/final_report.txt
echo "• Subdomains: $COMPANY_DIR/subdomains/" >> $COMPANY_DIR/final_report.txt
echo "• Ports: $COMPANY_DIR/ports/" >> $COMPANY_DIR/final_report.txt
echo "• Vulnerabilities: $COMPANY_DIR/vulnerabilities/" >> $COMPANY_DIR/final_report.txt
echo "• Scan Logs: $COMPANY_DIR/scan.log" >> $COMPANY_DIR/final_report.txt

echo "=========================================="
echo "✅ Scan Completed for: $DOMAIN"
echo "🏢 Company Folder: $COMPANY_NAME"
echo "⏱️  Duration: $DURATION seconds"
echo "=========================================="
echo "📊 Results:"
echo "   • Subdomains found: $SUBDOMAINS_COUNT"
echo "   • Live subdomains: $LIVE_SUBDOMAINS_COUNT"
echo "   • Open ports: $PORTS_COUNT"
echo "   • Total vulnerabilities: $TOTAL_VULNS"
echo "   • Critical/High: $CRITICAL_HIGH_COUNT"
echo "📁 All files saved to: $COMPANY_DIR"
echo "=========================================="

# Update scan log
echo "Scan completed at: $(date)" >> $SCAN_LOG
echo "Duration: $DURATION seconds" >> $SCAN_LOG
echo "Subdomains: $SUBDOMAINS_COUNT" >> $SCAN_LOG
echo "Live Subdomains: $LIVE_SUBDOMAINS_COUNT" >> $SCAN_LOG
echo "Open Ports: $PORTS_COUNT" >> $SCAN_LOG
echo "Vulnerabilities: $TOTAL_VULNS" >> $SCAN_LOG