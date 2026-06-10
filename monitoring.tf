data "ns_connection" "notification" {
  name     = "notification"
  contract = "datastore/gcp/notification"
  optional = true
}

locals {
  notification_channels = try(data.ns_connection.notification.outputs.notification_channels, [data.ns_connection.notification.outputs.notification_name], [])
}

# Alert when Cloud Scheduler attempts to fire the trigger but the Cloud Run Jobs
# `run` request is not accepted (response_code other than "ok"). A failed attempt
# means the scheduled execution never started. Only created when a "notification"
# datastore is connected.
resource "google_monitoring_alert_policy" "failed_attempts" {
  count = signum(length(local.notification_channels))

  display_name = "${local.resource_name}-failed"
  combiner     = "OR"

  conditions {
    display_name = "cloud scheduler attempt failed"

    condition_threshold {
      filter          = "resource.type = \"cloud_scheduler_job\" AND resource.label.job_id = \"${google_cloud_scheduler_job.this.name}\" AND metric.type = \"cloudscheduler.googleapis.com/job/attempt_count\" AND metric.label.response_code != \"ok\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      duration        = "0s"

      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_SUM"
      }
    }
  }

  notification_channels = local.notification_channels

  alert_strategy {
    auto_close = "1800s"
  }
}
