locals {
  # Cloud Run Admin API v2 endpoint that starts a job execution.
  # job_id is the full resource path: projects/{project}/locations/{location}/jobs/{job}
  run_url = "https://run.googleapis.com/v2/${local.job_id}:run"

  # Per-invocation env-var overrides applied to the execution. NULLSTONE_TRIGGER
  # lets app code distinguish a cron run from a manual run; NULLSTONE_TRIGGER_NAME
  # identifies which schedule fired it. containerOverrides is a list in the v2
  # REST API (with no "name", it applies to the job's first/primary container).
  run_body = {
    overrides = {
      containerOverrides = [
        {
          env = [
            { name = "NULLSTONE_TRIGGER", value = "cron" },
            { name = "NULLSTONE_TRIGGER_NAME", value = local.trigger_name },
          ]
        }
      ]
    }
  }
}

resource "google_cloud_scheduler_job" "this" {
  name        = local.resource_name
  region      = local.region
  description = "Cron trigger for Cloud Run Job ${local.job_name} (${local.block_name})"

  schedule         = var.schedule
  time_zone        = var.timezone
  attempt_deadline = var.attempt_deadline

  # When disabled, the job is created but paused so it never fires.
  paused = !var.enabled

  http_target {
    http_method = "POST"
    uri         = local.run_url

    # Cloud Scheduler requires the JSON body to be base64-encoded.
    body = base64encode(jsonencode(local.run_body))

    headers = {
      "Content-Type" = "application/json"
    }

    # Call the Google API with an OAuth 2.0 access token (not OIDC) minted for
    # the trigger SA. cloud-platform is the scope the Run Admin API expects.
    oauth_token {
      service_account_email = google_service_account.trigger.email
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
    }
  }

  depends_on = [
    google_project_service.cloudscheduler,
    google_service_account_iam_member.act_as_job_sa,
  ]
}
