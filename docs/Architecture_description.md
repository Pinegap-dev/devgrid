Below is the **technical English translation**, keeping the original structure, tone, and architectural literalness, suitable for a **Chief Architect** audience.

---

## Architecture Overview

The architecture implements a **minimal, controlled, and reproducible stack on Azure**, designed to expose a simple HTTP service on a Linux VM, with **defense in depth**, **infrastructure as code**, and **post-provisioning automation**, using **Terraform**, **Ansible**, and **GitHub Actions** as the delivery pipeline.

The design prioritizes:

* Deployment determinism
* Reduced attack surface
* Clear separation between infrastructure, configuration, and orchestration
* Ease of auditability and future extensibility

---

## Provider and Logical Isolation

* **Cloud Provider:** Microsoft Azure

* **Isolation:**

  * A **dedicated Resource Group** is used as the administrative and lifecycle boundary.
  * All stack resources are created and managed exclusively within this Resource Group, enabling full and predictable teardown.

---

## Network Layer

### Virtual Network (VNet)

* Address space: `10.10.0.0/16`

* Initial single subnet:

  * `10.10.1.0/24`

* The /16 allocation allows future expansion without readdressing (e.g., multiple subnets per tier or availability zone).

### Network Security Group (NSG)

* Directly associated with the **Subnet** (network-layer perimeter control).

* **Inbound rules:**

  * **SSH (22):** allowed exclusively from a parameterized CIDR.

    * The CIDR can be defined via Terraform variables or dynamically retrieved from **Azure Key Vault**.
  * **HTTP (80):** allowed from `0.0.0.0/0`.
  * **All other ports:** implicitly denied.

* **Outbound traffic** remains default (allowed), assuming an egress-controlled model at the host level.

---

## External Exposure

### Public IP

* Type: **Static**

* SKU: **Standard**

* Associated with a **Network Interface (NIC)**

* Provides a fixed IP for:

  * Operational access
  * Future DNS configuration
  * Deterministic Ansible automation

### Network Interface (NIC)

* Attached to subnet `10.10.1.0/24`.
* Inherits policies from the associated NSG.
* Serves as the single coupling point between networking and compute.

---

## Compute Layer

### Virtual Machine

* Operating System: **Ubuntu Server 22.04 LTS**

* Size: parameterized via Terraform

  * Example: `Standard_B1s`

* **Authentication:**

  * SSH key–based authentication only
  * Password login disabled

* The VM does not expose services beyond what is required for bootstrap and operation.

---

## Infrastructure Automation (Terraform)

* **Approach:** modular and decoupled

* **Core modules:**

  * `resource_group`
  * `network`
  * `nsg`
  * `public_ip`
  * `network_interface`
  * `vm`

* **Characteristics:**

  * Fully declarative infrastructure.
  * Explicit outputs for external consumption.
  * Automatic generation of a `hosts.ini` file containing:

    * VM public IP
    * SSH user
    * Private key path

* This inventory bridges the **Terraform → Ansible** lifecycle without manual intervention.

### Optional Azure Key Vault Integration

* Secure retrieval of:

  * Allowed SSH CIDR
  * SSH public key

* Removes sensitive values from source code and CI/CD pipelines.

---

## Configuration Automation (Ansible)

* **Execution:** post-provisioning, using the Terraform-generated inventory.

* **Playbook responsibilities:**

  * System update:

    * `apt update` and `apt dist-upgrade`
  * SSH hardening:

    * `PermitRootLogin no`
    * `PasswordAuthentication no`
  * Installation and activation of **Nginx**
  * Deployment of a static landing page:

    * *“Welcome to the TruckCo Logistics Portal. (Under Construction)”*
  * Host firewall configuration:

    * Enable **ufw**
    * Allow only:

      * TCP 22
      * TCP 80
    * Deny all other traffic

* Execution is **idempotent**, allowing safe reapplication.

---

## CI/CD Orchestration (GitHub Actions)

* **Workflow:** `deploy.yml`

* **Pipeline steps:**

  1. Repository checkout
  2. Installation of:

     * Terraform
     * Ansible
  3. Injection of the SSH private key via GitHub Secrets
  4. Terraform execution:

     * `init`
     * `plan`
     * `apply`
  5. Ansible execution:

     * `ansible-playbook -i hosts.ini playbook.yml`

* **Credentials and parameters:**

  * Azure ARM credentials (Service Principal)
  * SSH keys
  * Allowed CIDR
  * VM size
  * Key Vault usage flags

* All stored as **GitHub Actions Secrets or Variables**.

---

## Layered Security Controls

### Perimeter (Azure)

* NSG restricting inbound traffic.
* Optional Azure Key Vault for secrets and sensitive parameters.

### Host (VM)

* Local firewall (**ufw**) reinforcing NSG policies.
* Hardened SSH configuration.
* Minimal exposed services.

### Application

* Nginx listening only on HTTP/80.
* No active backend at this stage (controlled placeholder).

---

## Outputs and Primary Artifacts

### Terraform Outputs

* VM public IP address

### Automation Artifacts

* Automatically generated `hosts.ini`
* Ansible playbook executable independently and repeatably

---

## Architectural Considerations

* The architecture is **intentionally simple**, serving as:

  * A secure foundation for future evolution (TLS, WAF, Load Balancer, Scale Sets).
  * A reference pattern for unmanaged (IaaS) environments.

* All decisions are **reversible**, **versioned**, and **auditable**.

* There is no dependency on managed services beyond the minimum required for governance and security.

---

### Architectural Diagram

/diiagrams
