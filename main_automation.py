#!/usr/bin/env python3
import asyncio
import logging
from telegram_bot import telegram_bot

# Set up logging
logging.basicConfig(
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    level=logging.INFO
)

async def main():
    """Main function to start the bot"""
    print("🚀 Starting Bug Bounty Automation Bot...")
    telegram_bot.run()

if __name__ == "__main__":
    asyncio.run(main())