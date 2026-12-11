#!/usr/bin/env bash
# Checks run on the server to prove the controls work.
echo "HTTP should redirect (301):";   curl -sI http://localhost | head -1
echo "HTTPS should answer:";          curl -skI https://localhost | head -1
for p in xmlrpc.php wp-config.php wp-includes/; do
  printf "%-15s -> " "$p"; curl -sk -o /dev/null -w '%{http_code}\n' "https://localhost/$p"   # expect 403
done
echo "MariaDB should listen on 127.0.0.1 only:"; sudo ss -tlnp | grep 3306
echo "Services:"; systemctl is-active httpd php-fpm mariadb amazon-ssm-agent
# From an outside Windows PC:
#   Test-NetConnection <EIP> -Port 22    -> TcpTestSucceeded : False
#   Test-NetConnection <EIP> -Port 443   -> TcpTestSucceeded : True
