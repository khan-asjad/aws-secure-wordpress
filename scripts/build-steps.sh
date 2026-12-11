#!/usr/bin/env bash
# Reference: the commands used to build the server, run through Session Manager on
# Amazon Linux 2023. Documentation of the build, not an unattended installer.
# Replace YOUR-EIP with the instance's Elastic IP. No secrets are stored here.
set -euo pipefail

# 1. Stack
sudo dnf update -y
sudo dnf install -y httpd mod_ssl php php-fpm php-mysqlnd php-gd php-mbstring php-xml mariadb105-server wget
sudo systemctl enable --now httpd php-fpm mariadb

# 2. Database: run interactively, then create the DB and a least-privilege user
#    sudo mariadb-secure-installation
#    CREATE DATABASE wordpress;
#    CREATE USER 'wpuser'@'localhost' IDENTIFIED BY '<random password>';
#    GRANT ALL PRIVILEGES ON wordpress.* TO 'wpuser'@'localhost';
sudo cp ../configs/mariadb/bind-localhost.cnf /etc/my.cnf.d/
sudo systemctl restart mariadb

# 3. WordPress files and permissions
cd /tmp && wget -q https://wordpress.org/latest.tar.gz && tar -xzf latest.tar.gz
sudo cp -r wordpress/* /var/www/html/
# create wp-config.php from the sample, add DB settings + fresh salts from
# https://api.wordpress.org/secret-key/1.1/salt/ , then:
sudo chown -R apache:apache /var/www/html
sudo find /var/www/html -type d -exec chmod 755 {} \;
sudo find /var/www/html -type f -exec chmod 644 {} \;
sudo chmod 640 /var/www/html/wp-config.php

# 4. TLS (self-signed for a bare IP) + redirect + hardening
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/pki/tls/private/wp.key -out /etc/pki/tls/certs/wp.crt \
  -subj "/CN=YOUR-EIP" -addext "subjectAltName=IP:YOUR-EIP"
sudo chmod 600 /etc/pki/tls/private/wp.key
sudo sed -i 's#^SSLCertificateFile .*#SSLCertificateFile /etc/pki/tls/certs/wp.crt#; s#^SSLCertificateKeyFile .*#SSLCertificateKeyFile /etc/pki/tls/private/wp.key#' /etc/httpd/conf.d/ssl.conf
sudo cp ../configs/apache/*.conf /etc/httpd/conf.d/
sudo apachectl configtest && sudo systemctl restart httpd

# 5. Swap file (added after the out-of-memory incident, see INCIDENT.md)
sudo dd if=/dev/zero of=/swapfile bs=1M count=1024
sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile swap swap defaults 0 0' | sudo tee -a /etc/fstab
