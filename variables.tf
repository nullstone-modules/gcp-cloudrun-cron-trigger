variable "app_metadata" {
  description = <<EOF
Nullstone automatically injects metadata from the app module into this module through this variable.
This variable is a reserved variable for capabilities.
EOF

  type    = map(string)
  default = {}
}

variable "schedule" {
  description = <<EOF
The cron schedule that triggers the Cloud Run Job, in unix-cron format ("minute hour day-of-month month day-of-week").
Evaluated in the time zone given by `time_zone`.

Examples:
  "0 * * * *"   - every hour, on the hour
  "0 0 * * *"   - every day at midnight (default)
  "*/15 * * * *" - every 15 minutes
  "0 9 * * 1-5" - 9:00 every weekday
EOF

  type    = string
  default = "0 0 * * *"

  validation {
    condition     = length(trimspace(var.schedule)) > 0
    error_message = "schedule must be a non-empty unix-cron expression."
  }
}

variable "timezone" {
  description = <<EOF
The time zone in which `schedule` is evaluated, as an IANA database name (e.g. "America/New_York", "Europe/London").
Defaults to UTC. Note that schedules in zones that observe daylight saving time may run twice or be skipped around the transition.
EOF

  type    = string
  default = "Etc/UTC"
}

variable "enabled" {
  description = <<EOF
Whether the cron schedule is active. When false, the Cloud Scheduler job is created but paused, so it does not
trigger the Cloud Run Job until re-enabled. Use this to keep the schedule defined while temporarily turning it off.
EOF

  type    = bool
  default = true
}

variable "attempt_deadline" {
  description = <<EOF
How long Cloud Scheduler waits for the Cloud Run Jobs `run` request to be accepted before considering the attempt failed.
This bounds the dispatch (enqueue) of the execution, not the runtime of the job itself. Must be between 15s and 1800s.
EOF

  type    = string
  default = "180s"
}

locals {
  service_account_email = var.app_metadata["service_account_email"]

  # This module targets a connected Cloud Run Job. The job module injects
  # job_name and job_id (the full resource path) into app_metadata.
  job_name = lookup(var.app_metadata, "job_name", "")
  job_id   = lookup(var.app_metadata, "job_id", "")
}
