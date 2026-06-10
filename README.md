# gcp-cloudrun-cron-trigger

Nullstone capability that runs a Cloud Run **Job** on a cron schedule using **Cloud Scheduler**.

## How it works

```
Cloud Scheduler  ──(cron)──►  Cloud Run Jobs `run` API  ──►  Cloud Run Job execution
```

On each tick of the schedule, Cloud Scheduler makes an authenticated `POST` to the Cloud Run Admin API's
[`jobs.run`](https://cloud.google.com/run/docs/reference/rest/v2/projects.locations.jobs/run) endpoint for the
connected job. Unlike the Pub/Sub and GCS trigger modules — which route through Eventarc and a Cloud Workflow
because their event sources can't call the Jobs API directly — Cloud Scheduler can call the API itself, so
**no workflow or intermediary is required**.

The request carries env-var overrides so each execution starts with:

| Variable                 | Value                                                              |
|--------------------------|--------------------------------------------------------------------|
| `NULLSTONE_TRIGGER`      | `cron` — distinguishes a scheduled run from a manual run           |
| `NULLSTONE_TRIGGER_NAME` | the capability's name — identifies *which* schedule fired the run  |

This module provisions the Cloud Scheduler job, a dedicated service account, and the IAM bindings required to
start the job execution.

## How to use

This is a Nullstone *capability*. Attach it to a **Cloud Run Job** application in your stack and set a `schedule`.

### Step 1 — Set the schedule

| Variable            | Type      | Default        | Description                                                                                                                   |
|---------------------|-----------|----------------|-------------------------------------------------------------------------------------------------------------------------------|
| `schedule`          | `string`  | `"0 0 * * *"`  | Unix-cron expression (`minute hour day-of-month month day-of-week`). Defaults to daily at midnight.                           |
| `timezone`          | `string`  | `"Etc/UTC"`    | IANA time zone in which `schedule` is evaluated (e.g. `America/New_York`).                                                    |
| `attempt_deadline`  | `string`  | `"180s"`       | How long Cloud Scheduler waits for the `run` request to be accepted (15s–1800s). Bounds dispatch, not the job runtime.        |
| `enabled`           | `bool`    | `true`         | Whether the schedule is active. When `false`, the Cloud Scheduler job is created but paused and never fires until re-enabled. |

Examples:

```hcl
schedule = "*/15 * * * *"   # every 15 minutes
schedule = "0 9 * * 1-5"    # 9:00 every weekday
timezone = "America/New_York"
```

### Step 2 — Read the trigger inputs in your app

The job is started with two environment variables on each scheduled execution:

| Variable                  | Description                                                       |
|---------------------------|-------------------------------------------------------------------|
| `NULLSTONE_TRIGGER`       | Always `cron` for runs started by this capability.                |
| `NULLSTONE_TRIGGER_NAME`  | The name of the schedule (this capability's block name).          |

Example (Python):

```python
import os

if os.environ.get("NULLSTONE_TRIGGER") == "cron":
    schedule = os.environ.get("NULLSTONE_TRIGGER_NAME")
    print(f"Started by cron schedule: {schedule}")
else:
    print("Started manually")
```

> **Note:** these env vars are injected as per-execution overrides. They do not show up in the Job's static
> configuration in the GCP console — they are added at run time by Cloud Scheduler. A manual run (`nullstone run`)
> instead sets `NULLSTONE_TRIGGER=manual`, so your app tells the two apart by the value of `NULLSTONE_TRIGGER`.

## How to monitor (optional)

Connect a datastore satisfying the `datastore/gcp/notification` contract under the connection name `notification`,
and the module creates a Cloud Monitoring alert policy that fires when a Cloud Scheduler attempt fails (the
`run` request was not accepted, so the scheduled execution never started). Without a `notification` connection,
no alert policy is created.

## Limitations

- This capability targets Cloud Run **Jobs** only. Attaching it to a Cloud Run Service fails a precondition
  (`app_metadata.job_name` is empty).
- The `NULLSTONE_TRIGGER` / `NULLSTONE_TRIGGER_NAME` env-var contract is fixed. If your app needs different
  names, rename them inside your code.
- Cloud Scheduler is configured with **no retries**: a failed dispatch is not re-attempted before the next tick,
  which avoids accidentally starting a second execution for a single scheduled run. Failures surface in the
  Cloud Scheduler logs and (if configured) the monitoring alert above.
