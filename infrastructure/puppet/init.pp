# Puppet manifest for bastion server configuration
class supportbro::bastion {
  
  # Ensure required packages are installed
  package { ['git', 'vim', 'htop', 'jq', 'aws-cli', 'kubectl']:
    ensure => installed,
  }

  # Configure kubectl for EKS
  file { '/usr/local/bin/configure-kubectl.sh':
    ensure  => file,
    mode    => '0755',
    content => @("SCRIPT"/L)
      #!/bin/bash
      aws eks update-kubeconfig --region ${::aws_region} --name ${::cluster_name}
      | SCRIPT
  }

  # Install Nagios NRPE for monitoring
  package { 'nrpe':
    ensure => installed,
  }

  service { 'nrpe':
    ensure  => running,
    enable  => true,
    require => Package['nrpe'],
  }

  # Configure NRPE
  file { '/etc/nagios/nrpe.cfg':
    ensure  => file,
    mode    => '0644',
    content => template('supportbro/nrpe.cfg.erb'),
    notify  => Service['nrpe'],
  }

  # Security hardening
  file { '/etc/ssh/sshd_config':
    ensure  => file,
    mode    => '0600',
    content => template('supportbro/sshd_config.erb'),
    notify  => Service['sshd'],
  }

  service { 'sshd':
    ensure => running,
    enable => true,
  }

  # Firewall rules
  firewall { '100 allow ssh':
    dport  => 22,
    proto  => tcp,
    action => accept,
  }

  # Install Docker for local testing
  class { 'docker':
    ensure => present,
  }

  # Add admin users to docker group
  user { 'admin':
    groups => ['docker'],
  }

  # Monitoring agent configuration
  file { '/etc/monitoring/config.yaml':
    ensure  => file,
    mode    => '0644',
    content => @(YAML)
      metrics:
        enabled: true
        port: 9100
      logging:
        level: info
        format: json
      | YAML
  }

  # Cron job for log rotation
  cron { 'rotate-logs':
    command => '/usr/sbin/logrotate /etc/logrotate.conf',
    user    => 'root',
    hour    => 2,
    minute  => 0,
  }

  # Ensure /etc/hosts has cluster DNS
  host { 'kubernetes-api':
    ensure => present,
    ip     => $::kubernetes_api_ip,
  }
}

# Monitoring node configuration
class supportbro::monitoring {
  
  # Install Nagios
  package { 'nagios':
    ensure => installed,
  }

  service { 'nagios':
    ensure  => running,
    enable  => true,
    require => Package['nagios'],
  }

  # Nagios plugins
  package { ['nagios-plugins', 'nagios-plugins-contrib']:
    ensure => installed,
  }

  # Configure Nagios
  file { '/etc/nagios/nagios.cfg':
    ensure  => file,
    mode    => '0644',
    source  => 'puppet:///modules/supportbro/nagios.cfg',
    notify  => Service['nagios'],
  }

  # Install Prometheus exporters
  class { 'prometheus::node_exporter':
    version => '1.6.1',
  }

  # Install monitoring tools
  package { ['curl', 'netcat', 'telnet', 'tcpdump']:
    ensure => installed,
  }
}

# Apply configurations based on role
node /bastion/ {
  include supportbro::bastion
}

node /monitoring/ {
  include supportbro::monitoring
}
