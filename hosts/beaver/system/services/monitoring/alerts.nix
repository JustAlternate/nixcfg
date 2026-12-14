# Grafana alerting rules
let
  prom = "PBFA97CFB590B2093";
  loki = "P8E80F9AEF21F6940";

  mkRule =
    {
      uid,
      title,
      expr,
      threshold,
      datasourceUid ? prom,
      thresholdType ? "gt",
      for ? "1m",
      noDataState ? "OK",
      severity ? "warning",
      relativeFrom ? 300,
      annotations,
    }:
    {
      inherit
        uid
        title
        for
        noDataState
        annotations
        ;
      condition = "C";
      execErrState = "Error";
      labels.severity = severity;
      data = [
        {
          refId = "A";
          relativeTimeRange = {
            from = relativeFrom;
            to = 0;
          };
          inherit datasourceUid;
          model = {
            inherit expr;
            refId = "A";
          };
        }
        {
          refId = "B";
          datasourceUid = "__expr__";
          model = {
            type = "reduce";
            expression = "A";
            reducer = "last";
            refId = "B";
          };
        }
        {
          refId = "C";
          datasourceUid = "__expr__";
          model = {
            type = "threshold";
            expression = "B";
            refId = "C";
            conditions = [
              {
                evaluator = {
                  type = thresholdType;
                  params = [ threshold ];
                };
              }
            ];
          };
        }
      ];
    };

  mkGroup = name: rules: {
    orgId = 1;
    inherit name;
    folder = "Alerts";
    interval = "60s";
    rules = map mkRule rules;
  };
in
{
  systemdAlerts = mkGroup "systemd_failed_units" [
    {
      uid = "systemd-failed-units";
      title = "Systemd Failed Units";
      expr = "node_systemd_units{job=\"scraper\",state=\"failed\"}";
      threshold = 0;
      for = "5m";
      severity = "critical";
      annotations = {
        summary = "Systemd units in failed state on beaver";
        description = "One or more systemd units are in failed state for more than 5 minutes. Check `systemctl --failed` on beaver.";
      };
    }
  ];

  mailProbe = mkGroup "mail_probe" [
    {
      uid = "mail-probe-down";
      title = "Mail Server Probe Failed";
      expr = "mail_probe_success";
      threshold = 1;
      thresholdType = "lt";
      for = "2m";
      noDataState = "Alerting";
      severity = "critical";
      annotations = {
        summary = "Mail server end-to-end probe failed";
        description = "The mail-monitor service could not send and/or receive a test email within the timeout. Check Postfix and Dovecot on beaver.";
      };
    }
  ];

  serviceAvailability = mkGroup "service_availability" [
    {
      uid = "service-down";
      title = "Service Down";
      expr = "count by (instance) (probe_success == 0) > 0";
      threshold = 0;
      severity = "critical";
      annotations = {
        summary = "Service {{ $labels.instance }} is down";
        description = "The service has been down for more than 1 minute";
      };
    }
    {
      uid = "slow-response";
      title = "Slow Service Response";
      expr = "avg by (instance) (probe_duration_seconds) > 5";
      threshold = 0;
      annotations.summary = "Service {{ $labels.instance }} is responding slowly (>5s)";
    }
    {
      uid = "ssl-expiry";
      title = "SSL Certificate Expiring Soon";
      expr = "min by (instance) (probe_ssl_earliest_cert_expiry - time())";
      threshold = 604800;
      thresholdType = "lt";
      annotations.summary = "SSL certificate for {{ $labels.instance }} expires in less than 7 days";
    }
  ];

  systemHealth = mkGroup "system_health" [
    {
      uid = "high-cpu";
      title = "High CPU Usage";
      expr = "100 - (avg by (instance) (irate(node_cpu_seconds_total{mode='idle'}[5m])) * 100)";
      threshold = 80;
      for = "5m";
      annotations.summary = "CPU usage is above 80% on {{ $labels.instance }}";
    }
    {
      uid = "high-memory";
      title = "High Memory Usage";
      expr = "(node_memory_MemTotal_bytes - node_memory_MemAvailable_bytes) / node_memory_MemTotal_bytes * 100";
      threshold = 85;
      for = "5m";
      annotations.summary = "Memory usage is above 85% on {{ $labels.instance }}";
    }
    {
      uid = "root-disk-full";
      title = "Root Filesystem Full";
      expr = "(node_filesystem_size_bytes{mountpoint=\"/\"} - node_filesystem_avail_bytes{mountpoint=\"/\"}) / node_filesystem_size_bytes{mountpoint=\"/\"} * 100";
      threshold = 90;
      for = "5m";
      severity = "critical";
      annotations.summary = "Root filesystem usage is above 90% on {{ $labels.instance }}";
    }
    {
      uid = "disk-inodes";
      title = "Low Inodes Available";
      expr = "1 - (node_filesystem_files_free{mountpoint=\"/\"} / node_filesystem_files{mountpoint=\"/\"})";
      threshold = 0.9;
      for = "5m";
      severity = "critical";
      annotations.summary = "Less than 10% inodes available on {{ $labels.instance }}";
    }
    {
      # ESP is 256M and cannot be grown without Hetzner rescue. A kernel
      # image pair is ~86M; a rebuild with <95M free fails during the copy
      # phase (before old kernels are pruned). See hosts/beaver/system/default.nix.
      uid = "low-boot-space";
      title = "Boot ESP Almost Full";
      expr = "node_filesystem_avail_bytes{mountpoint=\"/boot\",fstype=\"vfat\"}";
      threshold = 100000000;
      thresholdType = "lt";
      for = "30m";
      annotations = {
        summary = "/boot has less than 100M free on {{ $labels.instance }}";
        description = "The ESP cannot fit a new kernel pair (~86M). Delete the oldest pair in /boot/kernels before the next nixos-rebuild, or the switch will fail mid-copy.";
      };
    }
    {
      uid = "var-disk-full";
      title = "Var Filesystem Full";
      expr = "(node_filesystem_size_bytes{mountpoint=\"/var\"} - node_filesystem_avail_bytes{mountpoint=\"/var\"}) / node_filesystem_size_bytes{mountpoint=\"/var\"} * 100";
      threshold = 90;
      for = "5m";
      severity = "critical";
      annotations.summary = "Var filesystem usage is above 90% on {{ $labels.instance }}";
    }
  ];

  logAlerts = mkGroup "log_alerts" [
    {
      uid = "error-spike";
      title = "Error Log Spike";
      expr = "sum(rate({host=\"beaver\"} | logfmt | label_format level=detected_level | level =~ `error` |~ `(?i).*.*` [5m])) > 10";
      threshold = 0;
      datasourceUid = loki;
      annotations.summary = "Error rate is above 10 errors per second";
    }
    {
      uid = "service-crash";
      title = "Service Crash Detected";
      expr = "sum(rate({host=\"beaver\", unit!~\"loki.service|grafana\\\\.service\"} |~ `Failed to start|entered failed state` [5m]))";
      threshold = 0;
      datasourceUid = loki;
      severity = "critical";
      annotations.summary = "A systemd service has crashed or failed to start";
    }
  ];

  # Worst-case normal gap is Mon,Thu 03:00 (+2h randomization) = 96h.
  backupAge = mkGroup "backup_age" [
    {
      uid = "backup-overdue";
      title = "Backup Overdue (>100h)";
      expr = "clamp_min(time() - max(node_systemd_timer_last_trigger_seconds{job=\"scraper\",name=\"restic-backups-beaver.timer\"}), 0)";
      threshold = 360000;
      for = "30m";
      noDataState = "Alerting";
      severity = "critical";
      relativeFrom = 3600;
      annotations = {
        summary = "No restic backup has run in over 100 hours on beaver";
        description = "The restic backup timer (restic-backups-beaver.timer) last triggered more than 100 hours ago. Check `systemctl status restic-backups-beaver.service` on beaver.";
      };
    }
  ];
}
