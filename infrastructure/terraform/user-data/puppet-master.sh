#!/bin/bash
# User data script for Puppet Master & Nagios Server

set -e

# Update system
apt-get update
apt-get upgrade -y

# Set hostname
hostnamectl set-hostname ${hostname}
echo "127.0.0.1 ${hostname}" >> /etc/hosts

################################################################################
# Install Puppet Server (Master)
################################################################################

# Download and install Puppet repository
wget https://apt.puppet.com/puppet7-release-jammy.deb
dpkg -i puppet7-release-jammy.deb
apt-get update

# Install Puppet Server
apt-get install -y puppetserver

# Configure Puppet Server memory (reduce for t3.medium)
sed -i 's/Xms2g/Xms512m/g' /etc/default/puppetserver
sed -i 's/Xmx2g/Xmx1g/g' /etc/default/puppetserver

# Start Puppet Server
systemctl enable puppetserver
systemctl start puppetserver

# Install Puppet agent on master too
apt-get install -y puppet-agent

# Add Puppet to PATH
echo 'export PATH=/opt/puppetlabs/bin:$PATH' >> /etc/profile
export PATH=/opt/puppetlabs/bin:$PATH

################################################################################
# Install Nagios Core
################################################################################

# Install dependencies
apt-get install -y \
    autoconf \
    gcc \
    libc6 \
    make \
    wget \
    unzip \
    apache2 \
    php \
    libapache2-mod-php \
    libgd-dev \
    libssl-dev \
    libmcrypt-dev \
    bc \
    gawk \
    dc \
    build-essential \
    snmp \
    libnet-snmp-perl \
    gettext

# Create Nagios user and group
useradd nagios -m -s /bin/bash
usermod -a -G nagios www-data

# Download and install Nagios Core
cd /tmp
NAGIOS_VERSION=4.4.14
wget https://github.com/NagiosEnterprises/nagioscore/releases/download/nagios-$NAGIOS_VERSION/nagios-$NAGIOS_VERSION.tar.gz
tar xzf nagios-$NAGIOS_VERSION.tar.gz
cd nagios-$NAGIOS_VERSION

./configure --with-httpd-conf=/etc/apache2/sites-enabled
make all
make install
make install-init
make install-commandmode
make install-config
make install-webconf

# Enable Apache modules
a2enmod rewrite
a2enmod cgi

# Set Nagios admin password (default: admin/admin)
htpasswd -cb /usr/local/nagios/etc/htpasswd.users nagiosadmin admin

# Download and install Nagios Plugins
cd /tmp
PLUGIN_VERSION=2.4.6
wget https://github.com/nagios-plugins/nagios-plugins/releases/download/release-$PLUGIN_VERSION/nagios-plugins-$PLUGIN_VERSION.tar.gz
tar xzf nagios-plugins-$PLUGIN_VERSION.tar.gz
cd nagios-plugins-$PLUGIN_VERSION

./configure --with-nagios-user=nagios --with-nagios-group=nagios
make
make install

# Install NRPE (Nagios Remote Plugin Executor)
cd /tmp
NRPE_VERSION=4.1.0
wget https://github.com/NagiosEnterprises/nrpe/releases/download/nrpe-$NRPE_VERSION/nrpe-$NRPE_VERSION.tar.gz
tar xzf nrpe-$NRPE_VERSION.tar.gz
cd nrpe-$NRPE_VERSION

./configure --enable-command-args
make all
make install
make install-config
make install-init

# Configure Nagios
cat > /usr/local/nagios/etc/objects/web-servers.cfg <<'EOF'
# Web Server Host Definitions

define host {
    use                     linux-server
    host_name               web-server-1
    alias                   SupportBro Web Server 1
    address                 WEB_SERVER_1_IP
    max_check_attempts      5
    check_period            24x7
    notification_interval   30
    notification_period     24x7
}

define host {
    use                     linux-server
    host_name               web-server-2
    alias                   SupportBro Web Server 2
    address                 WEB_SERVER_2_IP
    max_check_attempts      5
    check_period            24x7
    notification_interval   30
    notification_period     24x7
}

# Service Definitions

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     PING
    check_command           check_ping!100.0,20%!500.0,60%
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     SSH
    check_command           check_ssh
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     HTTP Frontend
    check_command           check_http!-p 3000
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     HTTP Backend API
    check_command           check_http!-p 5000 -u /api/health
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     CPU Load
    check_command           check_nrpe!check_load
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     Disk Usage
    check_command           check_nrpe!check_disk
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     Memory Usage
    check_command           check_nrpe!check_mem
}

define service {
    use                     generic-service
    host_name               web-server-1,web-server-2
    service_description     Total Processes
    check_command           check_nrpe!check_total_procs
}
EOF

# Add web-servers.cfg to nagios.cfg
echo "cfg_file=/usr/local/nagios/etc/objects/web-servers.cfg" >> /usr/local/nagios/etc/nagios.cfg

# Define NRPE check command
cat >> /usr/local/nagios/etc/objects/commands.cfg <<'EOF'

# NRPE Command
define command {
    command_name    check_nrpe
    command_line    $USER1$/check_nrpe -H $HOSTADDRESS$ -c $ARG1$
}
EOF

# Verify Nagios configuration
/usr/local/nagios/bin/nagios -v /usr/local/nagios/etc/nagios.cfg

# Start services
systemctl enable nagios
systemctl start nagios
systemctl restart apache2

################################################################################
# Install monitoring tools
################################################################################

apt-get install -y htop iotop sysstat net-tools

################################################################################
# Create Puppet manifests for web servers
################################################################################

mkdir -p /etc/puppetlabs/code/environments/production/manifests
mkdir -p /etc/puppetlabs/code/environments/production/modules/supportbro/manifests

cat > /etc/puppetlabs/code/environments/production/manifests/site.pp <<'PUPPET_EOF'
node /^web-server-.*/ {
  include supportbro::webserver
}
PUPPET_EOF

cat > /etc/puppetlabs/code/environments/production/modules/supportbro/manifests/webserver.pp <<'PUPPET_EOF'
class supportbro::webserver {
  
  # Install required packages
  package { ['nodejs', 'npm', 'git', 'build-essential']:
    ensure => installed,
  }

  # Install Node.js 18.x
  exec { 'install_nodejs_18':
    command => '/usr/bin/curl -fsSL https://deb.nodesource.com/setup_18.x | /usr/bin/bash - && /usr/bin/apt-get install -y nodejs',
    unless  => '/usr/bin/node -v | /usr/bin/grep -q "v18"',
    path    => '/usr/bin:/bin',
  }

  # Install PM2 for process management
  exec { 'install_pm2':
    command => '/usr/bin/npm install -g pm2',
    unless  => '/usr/bin/which pm2',
    require => Package['npm'],
    path    => '/usr/bin:/bin',
  }

  # Create application directory
  file { '/opt/supportbro':
    ensure => directory,
    owner  => 'ubuntu',
    group  => 'ubuntu',
    mode   => '0755',
  }

  # Install NRPE for Nagios monitoring
  package { ['nagios-nrpe-server', 'nagios-plugins']:
    ensure => installed,
  }

  # Configure NRPE
  file { '/etc/nagios/nrpe.cfg':
    ensure  => file,
    content => template('supportbro/nrpe.cfg.erb'),
    require => Package['nagios-nrpe-server'],
    notify  => Service['nagios-nrpe-server'],
  }

  # Start NRPE service
  service { 'nagios-nrpe-server':
    ensure  => running,
    enable  => true,
    require => Package['nagios-nrpe-server'],
  }

  # Configure firewall rules
  exec { 'allow_nrpe':
    command => '/usr/sbin/ufw allow 5666/tcp',
    unless  => '/usr/sbin/ufw status | /usr/bin/grep -q "5666"',
    path    => '/usr/sbin:/sbin:/usr/bin:/bin',
  }
}
PUPPET_EOF

# Create NRPE config template
mkdir -p /etc/puppetlabs/code/environments/production/modules/supportbro/templates

cat > /etc/puppetlabs/code/environments/production/modules/supportbro/templates/nrpe.cfg.erb <<'NRPE_EOF'
log_facility=daemon
pid_file=/var/run/nagios/nrpe.pid
server_port=5666
nrpe_user=nagios
nrpe_group=nagios
allowed_hosts=127.0.0.1,::1,PUPPET_MASTER_IP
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
NRPE_EOF

# Set Puppet autosign for agents
echo "*.ec2.internal" > /etc/puppetlabs/puppet/autosign.conf
echo "*.compute.internal" >> /etc/puppetlabs/puppet/autosign.conf
echo "*" >> /etc/puppetlabs/puppet/autosign.conf

################################################################################
# Completion
################################################################################

echo "Puppet Master and Nagios installation complete!"
echo "Nagios Web UI: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)/nagios"
echo "Username: nagiosadmin"
echo "Password: admin"
echo ""
echo "Puppet Server is running on port 8140"
