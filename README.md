# Secure WordPress on AWS EC2

A WordPress site deployed on a single EC2 instance in a custom VPC and hardened with layered security controls. I built it for the **Cloud Security Fundamentals** course at Eastern Michigan University (December 2026) and documented it in a full Cloud Security Deployment Guide.

**Stack:** Amazon Linux 2023 · Apache + mod_ssl · PHP-FPM · MariaDB 10.5 · WordPress
**AWS:** VPC, EC2 (t3.micro), Elastic IP, IAM, Systems Manager, CloudTrail, EventBridge, SNS, EBS/KMS
**Region:** us-east-2 (Ohio)

> The environment was torn down after grading. The screenshots below are the evidence. Account IDs, IP addresses, emails and passwords have been redacted.

![Architecture](diagram/architecture.png)

## Security controls

| # | Control | How it was verified |
|---|---|---|
| 1 | **MFA** on the AWS sign-in (plus Google 2-Step Verification) | MFA device registered ([17](screenshots/17-mfa-device.png)) |
| 2 | **Least-privilege IAM role** for the server (`AmazonSSMManagedInstanceCore` only, no stored keys) | Role has one policy ([04](screenshots/04-iam-role-permissions.png)) |
| 3 | **Custom VPC + security group**: inbound 80/443 only, no SSH, no database port, no ICMP | Port 22 and ping blocked from outside, 443 open ([18](screenshots/18-port-test-22-vs-443.png)) |
| 4 | **Keyless admin with SSM Session Manager**: no key pair and no port 22 | Shell as `ssm-user` ([09](screenshots/09-session-manager-terminal.png)); `StartSession` logged in CloudTrail ([19](screenshots/19-cloudtrail-event-history.png)) |
| 5 | **TLS + HTTP→HTTPS 301 redirect**, version banner hidden, security headers | `301` / `302` tests and `Syntax OK` ([13](screenshots/13-https-config.png)) |
| 6 | **Encrypted EBS (KMS) + IMDSv2 required** | Volume `Encrypted: Yes`, IMDSv2 `Required` ([06](screenshots/06-ec2-instance-details.png), [07](screenshots/07-ebs-encrypted.png)) |
| 7 | **App and DB hardening**: XML-RPC and `wp-config.php` blocked, no directory listing, file editor disabled; MariaDB bound to 127.0.0.1 with a least-privilege DB user | Three `403` results ([15](screenshots/15-hardening-403.png)); no file editors in the dashboard ([16](screenshots/16-tools-no-file-editor.png)); `127.0.0.1:3306` ([12](screenshots/12-db-and-wordpress-config.png)) |
| 8 | **Detection: CloudTrail → EventBridge → SNS email** on any security group change | Test rule triggered two alert emails ([20](screenshots/20-eventbridge-rule.png), [21](screenshots/21-alert-email.png)) |
| 9 | **Encrypted backup snapshot** | Snapshot `Completed`, `Encrypted` ([22](screenshots/22-snapshot-encrypted.png)) |
| 10 | **Patching with Systems Manager** (`AWS-RunPatchBaseline`) | Run Command `Success`, 0 errors ([23](screenshots/23-patch-success.png)) |
| – | **GuardDuty**: designed but not deployed (not available on this account type) | Documented as the production design |

## Incident handled during the build

After patching, the site went down with *"Error establishing a database connection"*. I traced it to the Linux out-of-memory killer stopping MariaDB on the 1 GiB instance, restored the services, and added swap. Full write-up: [INCIDENT.md](INCIDENT.md).

## What I'd change for production

- Domain name + trusted certificate (Let's Encrypt or AWS Certificate Manager) to remove the self-signed browser warning
- CloudFront or an Application Load Balancer with **AWS WAF** in front of the site
- Database on **Amazon RDS** in a private subnet, larger instance, Auto Scaling across two Availability Zones
- **GuardDuty**, a CloudTrail trail to S3 for long-term logs, AWS Backup daily snapshots, and patching in a weekly maintenance window
- CloudWatch alarms on memory, CPU and site availability

## Repository layout

```
configs/      Apache, MariaDB, WordPress and EventBridge settings used (no secrets)
scripts/      build-steps.sh (build commands for reference) and verify.sh (control tests)
diagram/      architecture.drawio + PNG
screenshots/  redacted evidence, numbered in build order
docs/         Cloud Security Deployment Guide (PDF)
```

## Skills demonstrated

AWS networking (VPC, subnets, route tables, IGW, security groups) · IAM least privilege · Linux server administration · Apache/TLS configuration · WordPress and MariaDB hardening · logging and alerting · backup · patch management · troubleshooting and incident write-up · technical documentation

## Author

Asjad Khan · M.S. Cybersecurity candidate, Eastern Michigan University · [khan-asjad.github.io](https://khan-asjad.github.io)
