#!/bin/bash
# User data script for Web Servers (Puppet Slaves)

set -e

# Update system
apt-get update
apt-get upgrade -y

# Set hostname
hostnamectl set-hostname ${hostname}
echo "127.0.0.1 ${hostname}" >> /etc/hosts

################################################################################
# Install Puppet Agent
################################################################################

# Download and install Puppet repository
wget https://apt.puppet.com/puppet7-release-jammy.deb
dpkg -i puppet7-release-jammy.deb
apt-get update

# Install Puppet agent
apt-get install -y puppet-agent

# Add Puppet to PATH
echo 'export PATH=/opt/puppetlabs/bin:$PATH' >> /etc/profile
export PATH=/opt/puppetlabs/bin:$PATH

# Configure Puppet agent
cat > /etc/puppetlabs/puppet/puppet.conf <<EOF
[main]
certname = ${hostname}
server = ${puppet_master}
environment = production
runinterval = 30m

[agent]
report = true
EOF

# Add Puppet master to hosts file
PUPPET_MASTER_IP="${puppet_master}"
echo "$PUPPET_MASTER_IP puppet puppet-master" >> /etc/hosts

# Start Puppet agent
systemctl enable puppet
systemctl start puppet

# Run Puppet agent for initial configuration
/opt/puppetlabs/bin/puppet agent --test || true

################################################################################
# Install Node.js 18.x
################################################################################

curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt-get install -y nodejs

# Verify Node.js installation
node --version
npm --version

################################################################################
# Install PM2 for process management
################################################################################

npm install -g pm2

# Configure PM2 to start on boot
pm2 startup systemd -u ubuntu --hp /home/ubuntu
systemctl enable pm2-ubuntu

################################################################################
# Install Git
################################################################################

apt-get install -y git

################################################################################
# Install NRPE for Nagios monitoring
################################################################################

apt-get install -y nagios-nrpe-server nagios-plugins nagios-plugins-contrib

# Download check_mem.pl plugin
wget -O /usr/lib/nagios/plugins/check_mem.pl https://raw.githubusercontent.com/justintime/nagios-plugins/master/check_mem/check_mem.pl
chmod +x /usr/lib/nagios/plugins/check_mem.pl

# Configure NRPE
NAGIOS_SERVER="${nagios_server}"

cat > /etc/nagios/nrpe.cfg <<NRPE_EOF
log_facility=daemon
pid_file=/var/run/nagios/nrpe.pid
server_port=5666
nrpe_user=nagios
nrpe_group=nagios
allowed_hosts=127.0.0.1,::1,$NAGIOS_SERVER
dont_blame_nrpe=0
allow_bash_command_substitution=0
debug=0
command_timeout=60
connection_timeout=300

# Commands
command[check_load]=/usr/lib/nagios/plugins/check_load -r -w .15,.10,.05 -c .30,.25,.20
command[check_disk]=/usr/lib/nagios/plugins/check_disk -w 20% -c 10% -p /
command[check_mem]=/usr/lib/nagios/plugins/check_mem.pl -w 80 -c 90
command[check_total_procs]=/usr/lib/nagios/plugins/check_procs -w 250 -c 400
command[check_zombie_procs]=/usr/lib/nagios/plugins/check_procs -w 5 -c 10 -s Z
command[check_users]=/usr/lib/nagios/plugins/check_users -w 5 -c 10
NRPE_EOF

# Allow NRPE through firewall
ufw allow 5666/tcp

# Start NRPE service
systemctl enable nagios-nrpe-server
systemctl restart nagios-nrpe-server

################################################################################
# Create application directory
################################################################################

mkdir -p /opt/supportbro
chown -R ubuntu:ubuntu /opt/supportbro

################################################################################
# Clone application (will be done manually or via CI/CD)
################################################################################

# Create deployment script for later use
cat > /home/ubuntu/deploy-supportbro.sh <<'DEPLOY_EOF'
#!/bin/bash
set -e

cd /opt/supportbro

# Clone repository if not exists
if [ ! -d ".git" ]; then
    git clone https://github.com/Sam123336/Cloud-Native-DevOps-Pipeline.git .
fi

# Pull latest changes
git pull origin main

# Install dependencies
cd support-ticket-system
npm install

cd ../support-frontend
npm install

# Create .env files
cat > /opt/supportbro/support-ticket-system/.env <<ENV_EOF
PORT=5000
MONGODB_URI=MONGODB_URI_PLACEHOLDER
JWT_SECRET=JWT_SECRET_PLACEHOLDER
GROQ_API_KEY=GROQ_API_KEY_PLACEHOLDER
TAVILY_API_KEY=TAVILY_API_KEY_PLACEHOLDER
CORS_ORIGINS=http://localhost:3000,http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):3000
ENV_EOF

cat > /opt/supportbro/support-frontend/.env <<ENV_EOF
REACT_APP_API_URL=http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):5000/api
REACT_APP_SOCKET_URL=http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):5000
REACT_APP_FRONTEND_URL=http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):3000
ENV_EOF

# Build frontend
cd /opt/supportbro/support-frontend
npm run build

# Start backend with PM2
cd /opt/supportbro/support-ticket-system
pm2 delete supportbro-backend || true
pm2 start src/server.js --name supportbro-backend

# Start frontend with PM2
cd /opt/supportbro/support-frontend
pm2 delete supportbro-frontend || true
pm2 serve build 3000 --name supportbro-frontend --spa

# Save PM2 configuration
pm2 save

echo "SupportBro deployment complete!"
echo "Backend: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):5000"
echo "Frontend: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):3000"
DEPLOY_EOF

chmod +x /home/ubuntu/deploy-supportbro.sh
chown ubuntu:ubuntu /home/ubuntu/deploy-supportbro.sh

################################################################################
# Install monitoring tools
################################################################################

apt-get install -y htop iotop sysstat net-tools curl wget

################################################################################
# Allow web traffic
################################################################################

ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 3000/tcp
ufw allow 5000/tcp
ufw --force enable

################################################################################
# Completion
################################################################################

echo "Web server setup complete!"
echo "Hostname: ${hostname}"
echo "Puppet Master: ${puppet_master}"
echo "Nagios Server: ${nagios_server}"
echo ""
echo "To deploy SupportBro application:"
echo "  sudo su - ubuntu"
echo "  ./deploy-supportbro.sh"
