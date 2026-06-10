resource "google_service_account" "trigger" {
  account_id  = "cron-trigger-${random_string.resource_suffix.result}"
  description = "Service account for triggering ${local.block_name} on a cron schedule"

  lifecycle {
    precondition {
      condition     = local.job_name != ""
      error_message = "gcp-cloudrun-cron-trigger targets a Cloud Run Job, but app_metadata.job_name is empty. Attach this capability to a Cloud Run Job application."
    }
  }
}

# Starting a job execution with containerOverrides (the NULLSTONE_TRIGGER env
# injection in scheduler.tf) requires run.jobs.runWithOverrides, which is NOT in
# roles/run.invoker. roles/run.jobsExecutorWithOverrides is the minimum
# predefined role that includes it. It is granted on the job itself by the
# parent app module via the job_iam_members output (see outputs.tf).

# The run call executes the job's containers as the job's own runtime service
# account, so the trigger SA must be allowed to act as it.
resource "google_service_account_iam_member" "act_as_job_sa" {
  service_account_id = "projects/${local.project_id}/serviceAccounts/${local.service_account_email}"
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.trigger.email}"
}
