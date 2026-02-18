#!/bin/bash

set -e

PROJECT_DIR=$(dirname "$(readlink -f "$0")")
cd "$PROJECT_DIR"

echo "🚀 Starting deployment for $(basename $PROJECT_DIR)..."

# Pull latest code
echo "📥 Pulling latest code..."
git pull origin main

# Activate virtual environment
source venv/bin/activate

# Install/update dependencies
echo "📦 Installing dependencies..."
pip install -q -r requirements.txt

# Restart application
PROJECT_NAME=$(basename $PROJECT_DIR)
echo "🔄 Restarting application..."
sudo supervisorctl restart $PROJECT_NAME
sudo supervisorctl restart ${PROJECT_NAME}-webhook

echo "✅ Deployment complete!"
