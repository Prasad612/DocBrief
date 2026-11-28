# GSP345 — Build Infrastructure with Terraform on Google Cloud

## 1. Lab Details

- **Lab ID:** GSP345
- **Project ID:** `qwiklabs-gcp-02-db40385ec24c`
- **Region:** `us-east4`
- **Zone:** `us-east4-b`
- **Terraform Google Provider:** `~> 6.0`
- **Network Module Version:** `10.0.0`

## 2. File Structure

```text
~/
├── main.tf
├── variables.tf
├── main.tf.backup
└── modules/
    ├── instances/
    │   ├── instances.tf
    │   └── variables.tf
    └── storage/
        └── storage.tf
```

`main.tf.backup` exists only if the backup command succeeded. The storage file is optional if the bucket resource was defined directly in the root configuration.

## 3. Root variables.tf

```hcl
variable "project_id" {
  type    = string
  default = "qwiklabs-gcp-02-db40385ec24c"
}

variable "region" {
  type    = string
  default = "us-east4"
}

variable "zone" {
  type    = string
  default = "us-east4-b"
}
```

## 4. Root main.tf

This configuration includes the provider, modules, VPC, and firewall. The GCS backend is commented out until the bucket exists.

```hcl
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  # Uncomment after the bucket exists.
  # backend "gcs" {
  #   bucket = "tf-bucket-557825"
  #   prefix = "terraform/state"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

module "instances" {
  source     = "./modules/instances"
  project_id = var.project_id
  region     = var.region
  zone       = var.zone
}

module "storage" {
  source = "./modules/storage"
}

module "vpc" {
  source  = "terraform-google-modules/network/google"
  version = "10.0.0"

  project_id   = var.project_id
  network_name = "tf-vpc-725081"
  routing_mode = "GLOBAL"

  subnets = [
    {
      subnet_name   = "subnet-01"
      subnet_ip     = "10.10.10.0/24"
      subnet_region = "us-east4"
    },
    {
      subnet_name   = "subnet-02"
      subnet_ip     = "10.10.20.0/24"
      subnet_region = "us-east4"
    }
  ]
}

resource "google_compute_firewall" "tf-firewall" {
  name    = "tf-firewall"
  network = "projects/${var.project_id}/global/networks/tf-vpc-725081"

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["0.0.0.0/0"]
}
```

## 5. modules/instances/variables.tf

```hcl
variable "project_id" {
  type = string
}

variable "region" {
  type = string
}

variable "zone" {
  type = string
}
```

## 6. modules/instances/instances.tf

The final intended configuration has two VMs. The third VM was created for Task 4 and removed for Task 5.

```hcl
resource "google_compute_instance" "tf-instance-1" {
  name         = "tf-instance-1"
  machine_type = "e2-standard-2"
  zone         = var.zone
  project      = var.project_id

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network    = "tf-vpc-725081"
    subnetwork = "subnet-01"
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
  EOT

  allow_stopping_for_update = true
}

resource "google_compute_instance" "tf-instance-2" {
  name         = "tf-instance-2"
  machine_type = "e2-standard-2"
  zone         = var.zone
  project      = var.project_id

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network    = "tf-vpc-725081"
    subnetwork = "subnet-02"
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
  EOT

  allow_stopping_for_update = true
}
```

## 7. modules/storage/storage.tf

Use this file if the bucket is managed through the storage module. Do not declare the same bucket again in root `main.tf`.

```hcl
resource "google_storage_bucket" "tf_bucket" {
  name                        = "tf-bucket-557825"
  location                    = "US"
  force_destroy               = true
  uniform_bucket_level_access = true
  project                     = "qwiklabs-gcp-02-db40385ec24c"
}
```

**Important:** The bucket was reported as missing during troubleshooting. Verify it exists before enabling the GCS backend.

## 8. Resources

| Resource | Configuration |
|---|---|
| `tf-instance-1` | `e2-standard-2`, Debian 12, `subnet-01` |
| `tf-instance-2` | `e2-standard-2`, Debian 12, `subnet-02` |
| `tf-instance-051819` | Created in Task 4, removed in Task 5 |
| `tf-vpc-725081` | Custom VPC, global routing |
| `subnet-01` | `10.10.10.0/24`, `us-east4` |
| `subnet-02` | `10.10.20.0/24`, `us-east4` |
| `tf-firewall` | Ingress TCP port 80 from `0.0.0.0/0` |
| `tf-bucket-557825` | Intended GCS remote-state bucket; verify existence |

## 9. Verification Commands

Run from Cloud Shell:

```bash
cd ~

terraform fmt -recursive
terraform validate
terraform state list
terraform plan
```

List Compute Engine instances:

```bash
gcloud compute instances list
```

Inspect the VPC and subnets:

```bash
gcloud compute networks describe tf-vpc-725081

gcloud compute networks subnets list \
  --filter="network:tf-vpc-725081"
```

Inspect the firewall:

```bash
gcloud compute firewall-rules describe tf-firewall
```

Inspect the bucket:

```bash
gcloud storage buckets describe gs://tf-bucket-557825
```

Inspect your Terraform files:

```bash
find . -maxdepth 3 -type f \
  -name "*.tf" \
  -not -path "./.terraform/*" -print
```

## 10. GCS Backend Configuration

Only after confirming the bucket exists, enable this block inside the root `terraform` block:

```hcl
backend "gcs" {
  bucket = "tf-bucket-557825"
  prefix = "terraform/state"
}
```

Then initialize the backend and migrate state if appropriate:

```bash
terraform init -migrate-state
```

Review any migration prompt carefully. Do not delete Terraform state files to resolve backend errors.

## 11. Task Summary

1. **Task 1:** Configure Terraform variables and the Google provider.
2. **Task 2:** Import and manage the existing VM instances using the instances module.
3. **Task 3:** Configure a GCS bucket for remote state.
4. **Task 4:** Change both VMs to `e2-standard-2` and create `tf-instance-051819`.
5. **Task 5:** Remove and destroy `tf-instance-051819`.
6. **Task 6:** Create the VPC and two subnets, then connect each VM to its subnet.
7. **Task 7:** Create the firewall rule to allow ingress TCP port 80.

**Note:** This document summarizes the intended configuration discussed during the lab. Check your actual Cloud Shell files and Google Cloud resources before treating every resource as confirmed.
