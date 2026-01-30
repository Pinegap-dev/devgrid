Below is a **formal STRIDE threat model** for this architecture, written in a **technical, audit-ready tone**, appropriate for a **Chief Architect, Security Architect, or governance review**.
It is intentionally literal, explicit about assumptions, and grounded in the actual design.

---

# Threat Modeling – STRIDE Analysis

## Scope and Assumptions

**In scope**

* Azure Resource Group and contained resources
* VNet, Subnet, NSG
* Public IP, NIC
* Linux VM (Ubuntu 22.04)
* SSH access path
* HTTP exposure via Nginx
* CI/CD pipeline (GitHub Actions)
* Terraform and Ansible automation
* Optional Azure Key Vault integration

**Out of scope (current phase)**

* TLS termination
* Application-layer authentication/authorization
* Backend services or data persistence
* Multi-instance or high-availability scenarios

**Trust boundaries**

1. Internet → Azure perimeter (NSG)
2. Azure network → VM host
3. CI/CD pipeline → Azure control plane
4. Terraform → Ansible handoff
5. Secrets storage → runtime usage

---

## STRIDE Analysis

### 1. Spoofing Identity

**Threats**

* Unauthorized SSH access by impersonating a trusted operator.
* Abuse of stolen GitHub Actions credentials or Service Principal.
* Impersonation of trusted IP ranges if CIDR is misconfigured.
* Use of compromised SSH private key.

**Existing Controls**

* SSH key–only authentication; password login disabled.
* SSH restricted by NSG to a specific CIDR.
* Optional Azure Key Vault for centralized secret storage.
* GitHub Actions secrets are not committed to source control.
* Service Principal authentication for Azure API access.

**Residual Risks**

* SSH private key compromise on developer or CI runner.
* GitHub Actions secret leakage through misconfigured workflows.
* CIDR overly permissive (e.g., `0.0.0.0/0` by mistake).

**Mitigations / Recommendations**

* Enforce short-lived SSH certificates (e.g., OpenSSH CA) in future iterations.
* Rotate SSH keys periodically.
* Restrict GitHub Actions workflow permissions (`permissions:` block).
* Enforce Azure AD Conditional Access on Service Principal.
* Add Azure Policy to deny NSG rules allowing SSH from `0.0.0.0/0`.

---

### 2. Tampering

**Threats**

* Modification of infrastructure state (Terraform drift).
* Alteration of VM configuration outside IaC.
* Malicious changes to Ansible playbooks or pipeline definitions.
* Tampering with `hosts.ini` between Terraform and Ansible steps.
* Unauthorized changes to Nginx configuration or firewall rules.

**Existing Controls**

* Infrastructure defined declaratively via Terraform.
* Idempotent Ansible execution.
* GitHub repository as the single source of truth.
* Limited exposed services on the VM.
* UFW enforcing host-level policy.

**Residual Risks**

* Manual changes via Azure Portal or SSH causing configuration drift.
* Compromised GitHub account pushing malicious changes.
* Insider threat modifying playbooks.

**Mitigations / Recommendations**

* Enable Terraform state locking and remote backend with access control.
* Run Terraform in `plan`-only mode on PRs with mandatory approval.
* Enable branch protection rules and signed commits.
* Use Azure Policy to detect and flag drift.
* Implement file integrity monitoring on the VM (e.g., auditd).

---

### 3. Repudiation

**Threats**

* Operators denying having applied changes.
* Lack of traceability for infrastructure or configuration changes.
* Ambiguity about who triggered a deployment or modification.

**Existing Controls**

* GitHub Actions logs provide execution trace.
* Terraform plan/apply logs.
* Git version history for IaC and automation.
* Azure Activity Logs for resource-level operations.

**Residual Risks**

* Logs retained for insufficient duration.
* Lack of correlation between CI/CD logs and Azure actions.
* SSH access not centrally logged.

**Mitigations / Recommendations**

* Enable log retention policies for GitHub Actions.
* Forward Azure Activity Logs to Log Analytics or SIEM.
* Enable SSH session logging and command auditing.
* Tag all Azure resources with deployment metadata (commit SHA, pipeline run ID).

---

### 4. Information Disclosure

**Threats**

* Exposure of SSH private keys.
* Leakage of ARM credentials from CI/CD.
* Accidental exposure of sensitive values in logs.
* Metadata service abuse from within the VM.
* Plain HTTP traffic interception (no TLS).

**Existing Controls**

* Secrets stored in GitHub Actions Secrets.
* Optional Azure Key Vault for sensitive values.
* No secrets hardcoded in Terraform or Ansible.
* Minimal services exposed.

**Residual Risks**

* Secrets echoed in logs due to misconfigured scripts.
* HTTP traffic visible to network observers.
* Secrets accessible to all jobs within the same GitHub repository.

**Mitigations / Recommendations**

* Mask secrets explicitly in CI logs.
* Use GitHub Environments with approval gates.
* Restrict IMDS access if not required.
* Introduce HTTPS with managed certificates in next iteration.
* Enforce least-privilege access to Key Vault secrets.

---

### 5. Denial of Service (DoS)

**Threats**

* Flooding HTTP (port 80) causing service unavailability.
* SSH brute-force attempts exhausting resources.
* Resource exhaustion on a small VM size.
* CI/CD abuse triggering excessive deployments.

**Existing Controls**

* NSG limits exposed ports.
* SSH restricted by CIDR.
* Minimal attack surface.
* Static content only (low CPU overhead).

**Residual Risks**

* No rate limiting at network or application layer.
* No DDoS protection explicitly enabled.
* Single-instance architecture (no redundancy).

**Mitigations / Recommendations**

* Enable Azure DDoS Standard if exposure increases.
* Introduce Application Gateway or Front Door with rate limiting.
* Add Nginx rate limiting rules.
* Monitor CPU/network usage and alert on anomalies.
* Restrict who can trigger deployment workflows.

---

### 6. Elevation of Privilege

**Threats**

* SSH user escalating to root improperly.
* Compromised VM accessing Azure APIs with excessive permissions.
* Abuse of Service Principal permissions.
* Privilege escalation via misconfigured sudo or services.

**Existing Controls**

* Root SSH login disabled.
* Password authentication disabled.
* Minimal services installed.
* Service Principal scoped only to required resources (assumed).

**Residual Risks**

* Sudo misconfiguration on the VM.
* Over-privileged Service Principal.
* Exploitable kernel or package vulnerability.

**Mitigations / Recommendations**

* Enforce least-privilege RBAC for the Service Principal.
* Regular OS patching (already partially addressed).
* Disable unused sudo privileges.
* Consider Azure Managed Identity instead of secrets.
* Run security baseline scanning (CIS) on the VM.

---

## Summary Risk Posture

**Overall Risk Level:** Low to Medium (appropriate for an initial IaaS baseline)

**Strengths**

* Clear trust boundaries.
* Defense-in-depth (NSG + host firewall).
* No password-based authentication.
* Deterministic, auditable automation.
* Minimal exposed surface.

**Primary Gaps (by design stage)**

* No TLS / HTTPS.
* No application-layer authentication.
* Single-instance availability.
* Limited runtime observability.

---

## Architectural Trajectory (Security-Driven)

This STRIDE analysis supports the following **logical evolution path**:

1. Introduce HTTPS (certificates + TLS termination).
2. Add Application Gateway / Front Door (WAF + rate limiting).
3. Replace SSH keys with short-lived identities.
4. Enforce policy-as-code (Azure Policy + CI gates).
5. Centralize logging and threat detection.

