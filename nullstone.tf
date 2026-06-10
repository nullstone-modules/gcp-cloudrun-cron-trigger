data "ns_workspace" "this" {}

data "ns_capability" "this" {}

// Generate a random suffix to ensure uniqueness of resources
resource "random_string" "resource_suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = false
  special = false
}

locals {
  labels        = { for k, v in data.ns_workspace.this.tags : lower(k) => v }
  block_name    = data.ns_workspace.this.block_name
  cap_name      = data.ns_capability.this.name
  resource_name = "${data.ns_workspace.this.block_ref}-${random_string.resource_suffix.result}"

  # NULLSTONE_TRIGGER_NAME identifies which schedule fired the run so app code
  # can tell cron runs apart from one another (and from manual runs). The
  # capability's name is the schedule's name in Nullstone.
  trigger_name = local.cap_name
}
