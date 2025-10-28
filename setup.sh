#!/bin/bash

echo "Setting up Bug Bounty Telegram Bot..."

# Create necessary directories
mkdir -p config scripts reports data

# Create config file
cat > config/config.yaml << EOL
telegram:
  token: "YOUR_TELEGRAM_BOT_TOKEN_HERE"
  allowed_users:
    - "YOUR_TELEGRAM_USER_ID_HERE"

scanning:
  nuclei_templates: "/root/nuclei-templates"
  timeout: 3600
  max_subdomains: 1000
  max_scan_time: 1800
EOL

# Create requirements file
cat > requirements.txt << EOL
python-telegram-bot==20.7
requests
pyyaml
asyncio
python-dotenv
flask
EOL

echo "Setup complete!"
echo "Please edit config/config.yaml with your Telegram bot token and user ID."
echo "Then run: docker-compose up -d --build"