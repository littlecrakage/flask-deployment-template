#!/bin/bash

# This script sets up a new Flask project on the server
# Run as: bash project-setup.sh

set -e

# Get project details
read -p "Project name (e.g., my-app): " PROJECT_NAME
read -p "Domain name (e.g., myapp.com): " DOMAIN
read -p "App port (e.g., 5000): " APP_PORT
read -p "Webhook port (e.g., 9000): " WEBHOOK_PORT
read -p "GitHub username: " GITHUB_USER
read -p "GitHub repository: " GITHUB_REPO
read -sp "Webhook secret (generate with: openssl rand -hex 32): " WEBHOOK_SECRET
echo ""

PROJECT_DIR="/var/www/$PROJECT_NAME"

echo "🚀 Setting up project: $PROJECT_NAME"

# Clone repository
echo "📥 Cloning repository..."
git clone https://github.com/$GITHUB_USER/$GITHUB_REPO.git $PROJECT_DIR
cd $PROJECT_DIR

# Create virtual environment
echo "🐍 Creating virtual environment..."
python3 -m venv venv
source venv/bin/activate

# Install dependencies
echo "📦 Installing dependencies..."
pip install -q -r requirements.txt

# Create .env file
echo "📝 Creating .env file..."
cat > .env << EOF
SECRET_KEY=$(openssl rand -hex 32)
PROJECT_NAME=$PROJECT_NAME
PORT=$APP_PORT
WEBHOOK_SECRET=$WEBHOOK_SECRET
WEBHOOK_PORT=$WEBHOOK_PORT
EOF

# Make deploy script executable
chmod +x deploy.sh

# Create Nginx config
echo "🌐 Configuring Nginx..."
sudo tee /etc/nginx/sites-available/$PROJECT_NAME > /dev/null << EOF
server {
    listen 80;
    server_name $DOMAIN;

    location / {
        proxy_pass http://127.0.0.1:$APP_PORT;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location /webhook/ {
        proxy_pass http://127.0.0.1:$WEBHOOK_PORT/webhook/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
EOF

# Enable Nginx site
sudo ln -sf /etc/nginx/sites-available/$PROJECT_NAME /etc/nginx/sites-enabled/$PROJECT_NAME
sudo nginx -t
sudo systemctl reload nginx

# Create Supervisor config for main app
echo "👔 Configuring Supervisor..."
sudo tee /etc/supervisor/conf.d/$PROJECT_NAME.conf > /dev/null << EOF
[program:$PROJECT_NAME]
directory=$PROJECT_DIR
command=$PROJECT_DIR/venv/bin/python run.py
user=$USER
autostart=true
autorestart=true
stopasgroup=true
killasgroup=true
stderr_logfile=/var/log/$PROJECT_NAME.err.log
stdout_logfile=/var/log/$PROJECT_NAME.out.log
EOF

# Create Supervisor config for webhook
sudo tee /etc/supervisor/conf.d/${PROJECT_NAME}-webhook.conf > /dev/null << EOF
[program:${PROJECT_NAME}-webhook]
directory=$PROJECT_DIR
command=$PROJECT_DIR/venv/bin/python webhook.py
user=$USER
autostart=true
autorestart=true
stopasgroup=true
killasgroup=true
stderr_logfile=/var/log/${PROJECT_NAME}-webhook.err.log
stdout_logfile=/var/log/${PROJECT_NAME}-webhook.out.log
EOF

# Reload Supervisor
sudo supervisorctl reread
sudo supervisorctl update
sudo supervisorctl start $PROJECT_NAME
sudo supervisorctl start ${PROJECT_NAME}-webhook

# Set permissions
chown -R $USER:$USER $PROJECT_DIR

echo ""
echo "✅ Project setup complete!"
echo ""
echo "📋 Summary:"
echo "  Project: $PROJECT_NAME"
echo "  Domain: $DOMAIN"
echo "  App URL: http://$DOMAIN"
echo "  Webhook URL: http://$DOMAIN/webhook/deploy"
echo ""
echo "🔧 Next steps:"
echo "  1. Setup GitHub webhook:"
echo "     - URL: http://$DOMAIN/webhook/deploy"
echo "     - Content type: application/json"
echo "     - Secret: [the webhook secret you entered]"
echo "     - Events: Just the push event"
echo ""
echo "  2. Optional - Setup SSL:"
echo "     sudo certbot --nginx -d $DOMAIN"
echo ""
echo "  3. Test deployment:"
echo "     - Make a change to your repo"
echo "     - git push"
echo "     - Watch it auto-deploy! 🎉"
echo ""
echo "📊 Useful commands:"
echo "  sudo supervisorctl status $PROJECT_NAME"
echo "  sudo tail -f /var/log/$PROJECT_NAME.out.log"
echo "  cd $PROJECT_DIR && ./deploy.sh"
