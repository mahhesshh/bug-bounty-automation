# Create the scripts directory
mkdir -p scripts

# Create all scripts at once
cat > scripts/create_all_scripts.sh << 'EOL'
#!/bin/bash

echo "Creating all bug bounty automation scripts..."

# Create recon.sh
cat > recon.sh << 'RECON'
#!/bin/bash

DOMAIN=$1
COMPANY_NAME=$(echo $DOMAIN | sed 's/\./-/g')
REPORT_BASE="/app/reports"
COMPANY_DIR="$REPORT_BASE/$COMPANY_NAME"
SUBDOMAIN_DIR="$COMPANY_DIR/subdomains"
SCAN_DIR="$COMPANY_DIR/scans"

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

cat $SUBDOMAIN_DIR/subfinder.txt $SUBDOMAIN_DIR/amass.txt $SUBDOMAIN_DIR/assetfinder.txt | sort -u > $SUBDOMAIN_DIR/all_subdomains.txt

echo "[+] Resolving subdomains..."
cat $SUBDOMAIN_DIR/all_subdomains.txt | httpx -silent > $SUBDOMAIN_DIR/live_subdomains.txt

echo "[+] Gathering domain information..."
whois $DOMAIN > $SCAN_DIR/whois.txt 2>/dev/null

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
RECON

# Create nuclei_scan.sh
cat > nuclei_scan.sh << 'NUCLEI'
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
NUCLEI

# Create port_scan.sh
cat > port_scan.sh << 'PORTS'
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

mkdir -p $PORT_DIR

if [ ! -f "$SUBDOMAINS_FILE" ]; then
    echo "[-] No subdomains found. Running recon first..."
    /app/scripts/recon.sh $DOMAIN
fi

echo "[+] Scanning top ports for subdomains..."
head -20 $SUBDOMAINS_FILE | naabu -top-ports 100 -silent > $PORT_DIR/subdomain_ports.txt

echo "[+] Detailed scan for main domain..."
naabu -host $DOMAIN -p - -silent > $PORT_DIR/main_domain_ports.txt

echo "[+] Scanning web ports..."
if [ -f "$SUBDOMAIN_DIR/live_subdomains.txt" ]; then
    naabu -l $SUBDOMAIN_DIR/live_subdomains.txt -p 80,443,8080,8443,3000,5000,8000,8008 -silent > $PORT_DIR/web_ports.txt
fi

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
PORTS

# Create full_scan.sh
cat > full_scan.sh << 'FULL'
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

mkdir -p $COMPANY_DIR

SCAN_LOG="$COMPANY_DIR/scan.log"
echo "Full Security Scan for: $DOMAIN" > $SCAN_LOG
echo "Started at: $(date)" >> $SCAN_LOG
echo "Company Directory: $COMPANY_DIR" >> $SCAN_LOG
echo "==========================================" >> $SCAN_LOG

echo "[1/4] 🔍 Running reconnaissance..." | tee -a $SCAN_LOG
/app/scripts/recon.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[2/4] 🔓 Running port scan..." | tee -a $SCAN_LOG
/app/scripts/port_scan.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[3/4] 📡 Running vulnerability scan..." | tee -a $SCAN_LOG
/app/scripts/nuclei_scan.sh $DOMAIN >> $SCAN_LOG 2>&1

echo "[4/4] 📊 Generating final report..." | tee -a $SCAN_LOG

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

SUBDOMAINS_COUNT=$(cat $COMPANY_DIR/subdomains/all_subdomains.txt 2>/dev/null | wc -l || echo 0)
LIVE_SUBDOMAINS_COUNT=$(cat $COMPANY_DIR/subdomains/live_subdomains.txt 2>/dev/null | wc -l || echo 0)
PORTS_COUNT=$(cat $COMPANY_DIR/ports/subdomain_ports.txt $COMPANY_DIR/ports/main_domain_ports.txt $COMPANY_DIR/ports/web_ports.txt 2>/dev/null | sort -u | wc -l || echo 0)

CRITICAL_HIGH_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_critical_high.json 2>/dev/null || echo 0)
MEDIUM_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_medium.json 2>/dev/null || echo 0)
LOW_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_low.json 2>/dev/null || echo 0)
INFO_COUNT=$(jq length $COMPANY_DIR/vulnerabilities/nuclei_info.json 2>/dev/null || echo 0)
TOTAL_VULNS=$((CRITICAL_HIGH_COUNT + MEDIUM_COUNT + LOW_COUNT + INFO_COUNT))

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

echo "Scan completed at: $(date)" >> $SCAN_LOG
echo "Duration: $DURATION seconds" >> $SCAN_LOG
echo "Subdomains: $SUBDOMAINS_COUNT" >> $SCAN_LOG
echo "Live Subdomains: $LIVE_SUBDOMAINS_COUNT" >> $SCAN_LOG
echo "Open Ports: $PORTS_COUNT" >> $SCAN_LOG
echo "Vulnerabilities: $TOTAL_VULNS" >> $SCAN_LOG
FULL

# Make all scripts executable
chmod +x recon.sh nuclei_scan.sh port_scan.sh full_scan.sh

echo "✅ All scripts created successfully!"
echo "📁 Scripts location: $(pwd)"
echo "🔧 All scripts are executable"
EOL

# Make the creation script executable and run it
chmod +x scripts/create_all_scripts.sh
cd scripts && ./create_all_scripts.sh