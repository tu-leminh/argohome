{{/*
One Homepage tile per pool disk (.Values.disks), matched by serial since
device names can change between boots. The metrics come from the nix flake's
smart-selftest-metrics timer (smart_selftest_*, smart_disk_*) and
smartctl_exporter (temperature). A prometheusmetric widget shows at most four
metrics, so each tile has three widgets, the same slots on every disk:

  Short test             power-on time since the newest completed short test
                         (weekly; there are no long tests)
  Failed                 whether the newest self-test failed
  Temp
  Wear                   rated endurance used: the vendor's figure on SSDs,
                         head load cycles against .ratedLoadCycles on HDDs
  Power-on               lifetime power-on time
  HDD: Spin-ups 24h, Head parks 24h
  SSD: Written 24h, Read 24h
  Health (third widget): Reallocated, Pending, Uncorrectable sectors; on
  NVMe (.nvme) media errors, critical warning, available spare; on SAS
  (.sas) grown defects and uncorrected read/write errors
*/}}
{{- define "homepage.diskMetric" -}}
type: prometheusmetric
url: http://vmsingle-vm.infra.svc:8428
refreshInterval: 300000
{{- end }}

{{- define "homepage.diskTiles" -}}
{{- range .Values.disks }}
{{- $sel := printf "serial_number=%q" .serial }}
- {{ .name | quote }}:
    icon: https://raw.githubusercontent.com/walkxcode/dashboard-icons/main/png/scrutiny.png
    href: https://grafana.epricesx.duckdns.org/d/bcachefs
    description: {{ .description | quote }}
    widgets:
      - {{- include "homepage.diskMetric" . | nindent 8 }}
        metrics:
          - label: Short test
            query: max(smart_selftest_last_age_seconds{ {{- $sel }},type="short"})
            format: { type: duration }
          - label: Failed
            query: sum(smart_selftest_last_failed{ {{- $sel }}}) or vector(0)
            format: { type: number }
          - label: Temp
            query: max(smartctl_device_temperature{temperature_type="current"} * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number, suffix: "°C" }
      - {{- include "homepage.diskMetric" . | nindent 8 }}
        metrics:
          - label: Wear
            {{- if eq .kind "hdd" }}
            query: 100 * max(smart_disk_load_cycles{ {{- $sel }}}) / {{ .ratedLoadCycles }}
            {{- else }}
            query: max(smart_disk_endurance_used_percent{ {{- $sel }}})
            {{- end }}
            format: { type: percent, options: { maximumFractionDigits: 0 } }
          - label: Power-on
            query: max(smart_disk_power_on_seconds{ {{- $sel }}})
            format: { type: duration }
          {{- if eq .kind "hdd" }}
          - label: Spin-ups 24h
            query: max(increase(smart_disk_start_stops{ {{- $sel }}}[24h])) or vector(0)
            format: { type: number }
          - label: Head parks 24h
            query: max(increase(smart_disk_load_cycles{ {{- $sel }}}[24h])) or vector(0)
            format: { type: number }
          {{- else }}
          - label: Written 24h
            query: max(increase(smart_disk_written_bytes{ {{- $sel }}}[24h]))
            format: { type: bytes }
          - label: Read 24h
            query: max(increase(smart_disk_read_bytes{ {{- $sel }}}[24h]))
            format: { type: bytes }
          {{- end }}
      - {{- include "homepage.diskMetric" . | nindent 8 }}
        metrics:
          {{- if .nvme }}
          - label: Media errors
            query: max(smartctl_device_media_errors * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number }
          - label: Critical warn
            query: max(smartctl_device_critical_warning * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number }
          - label: Spare
            query: max(smartctl_device_available_spare * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: percent, options: { maximumFractionDigits: 0 } }
          {{- else if .sas }}
          - label: Grown defects
            query: max(smartctl_scsi_grown_defect_list * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number }
          - label: Uncorr read
            query: max(smartctl_read_total_uncorrected_errors * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number }
          - label: Uncorr write
            query: max(smartctl_write_total_uncorrected_errors * on(device) group_left smartctl_device{ {{- $sel }}})
            format: { type: number }
          {{- else }}
          {{- range list (list "Reallocated" "Reallocated_Sector_Ct") (list "Pending" "Current_Pending_Sector") (list "Uncorrectable" "Offline_Uncorrectable|Reported_Uncorrect") }}
          - label: {{ index . 0 }}
            query: max(smartctl_device_attribute{attribute_name=~"{{ index . 1 }}",attribute_value_type="raw"} * on(device) group_left smartctl_device{ {{- $sel }}}) or vector(0)
            format: { type: number }
          {{- end }}
          {{- end }}
{{- end }}
{{- end }}
