from flask import Flask, request, abort
import hmac
import hashlib
import subprocess
import os
from dotenv import load_dotenv

load_dotenv()

app = Flask(__name__)
SECRET = os.environ.get('WEBHOOK_SECRET', '').encode()
DEPLOY_SCRIPT = os.path.join(os.path.dirname(__file__), 'deploy.sh')

@app.route('/webhook/deploy', methods=['POST'])
def deploy():
    # Verify GitHub signature
    signature = request.headers.get('X-Hub-Signature-256')
    if not signature:
        print("❌ No signature provided")
        abort(401)
    
    mac = hmac.new(SECRET, request.data, hashlib.sha256)
    expected = 'sha256=' + mac.hexdigest()
    
    if not hmac.compare_digest(signature, expected):
        print("❌ Invalid signature")
        abort(403)
    
    # Only deploy on push to main
    payload = request.get_json()
    if payload.get('ref') != 'refs/heads/main':
        return 'Not main branch, skipping', 200
    
    print("✅ Webhook verified, starting deployment...")
    
    # Run deployment script
    subprocess.Popen([DEPLOY_SCRIPT])
    
    return 'Deploying...', 200

@app.route('/health')
def health():
    return {'status': 'healthy'}, 200

if __name__ == '__main__':
    port = int(os.environ.get('WEBHOOK_PORT', 9000))
    app.run(host='0.0.0.0', port=port)
