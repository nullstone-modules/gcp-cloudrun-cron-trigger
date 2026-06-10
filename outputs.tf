output "job_iam_members" {
  value = [
    {
      # Starting an execution with containerOverrides (the NULLSTONE_TRIGGER env
      # injection in scheduler.tf) needs run.jobs.runWithOverrides, which is NOT
      # in roles/run.invoker. roles/run.jobsExecutorWithOverrides is the minimum
      # predefined role that includes it (run.jobs.run + run.jobs.runWithOverrides
      # + run.executions.cancel, nothing else). The parent app module binds this
      # on the Cloud Run Job itself.
      name   = "allow-exec-override"
      role   = "roles/run.jobsExecutorWithOverrides"
      member = "serviceAccount:${google_service_account.trigger.email}"
    }
  ]
}
