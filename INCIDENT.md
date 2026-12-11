# Incident: database stopped by memory exhaustion

**Date:** December 7, 2026 · **System:** `wp-secure-web` (t3.micro, 1 GiB RAM) · **Impact:** site down, admin access lost

## Symptoms
- The site showed **"Error establishing a database connection"**.
- Session Manager reported the SSM agent as **Offline**, so the server couldn't be reached for administration.
- EC2 status checks still passed (3/3), so the instance itself was running.

## Diagnosis
1. Rebooted the instance to restore the agent and regain a shell.
2. Checked the kernel log from the previous boot:
   ```
   sudo journalctl -k -b -1 | grep -iE "out of memory|killed process"
   ```
   Result: `Out of memory: Killed process 1823 (mariadbd)`.
3. **Root cause:** WordPress, MariaDB, the SSM agent and background package tasks together used up the ~1 GiB of RAM. The Linux OOM killer stopped the largest process, the database.

![OOM log](screenshots/24-oom-log.png)

## Remediation
- Added a persistent 1 GiB swap file (`/swapfile`, listed in `/etc/fstab`).
- Confirmed `httpd`, `php-fpm`, `mariadb` and `amazon-ssm-agent` were all `active` and the site loaded again.

![Remediation](screenshots/25-services-swap.png)

## Prevention in production
- Right-size the instance (t3.small or larger) or move the database to Amazon RDS.
- Run patching in a maintenance window.
- Add CloudWatch alarms for memory (via the CloudWatch agent) and an availability check on the site.

## Lesson learned
An availability failure can also cut off the security tooling. When the agent died, Session Manager access went with it. Monitoring has to cover resource health as well as security events.
