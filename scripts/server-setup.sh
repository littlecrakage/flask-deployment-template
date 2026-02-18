#!/bin/bash

# This script sets up a fresh server for Flask deployments
# Run as: sudo bash server-setup.sh

set -e

echo "🔧 Setting up server for Flask deployments..."

# Update system
echo "📦 Updating system..."
apt-get update
apt-get upgrade -y

# Install dependencies
echo "📦 Installing dependencies..."
apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    nginx \
    supervisor \
    git \
    certbot \
    python3-certbot-nginx

# Configure firewall
echo "🔥 Configuring firewall..."
ufw allow 'Nginx Full'
ufw allow OpenSSH
ufw --force enable

# Create projects directory
echo "📁 Creating projects directory..."
mkdir -p /var/www
chown -R $SUDO_USER:$SUDO_USER /var/www

# Add user to www-data group
usermod -a -G www-data $SUDO_USER

# Enable services
echo "🚀 Enabling services..."
systemctl enable nginx
systemctl enable supervisor
systemctl start nginx
systemctl start supervisor

echo "✅ Server setup complete!"
echo ""
echo "Next steps:"
echo "1. Logout and login again (for group changes)"
echo "2. Run project-setup.sh for each project"
