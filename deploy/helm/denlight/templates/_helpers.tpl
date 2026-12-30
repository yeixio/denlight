{{/*
The chart's name in resource names and labels: nameOverride, or denlight.
An install made with the chart from before the project was renamed sets
nameOverride: matinee, so its Deployment, volumes and database keep their
names (a Deployment's labels can't change, and volumes go by name).
*/}}
{{- define "denlight.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "denlight.fullname" -}}
{{- $name := include "denlight.name" . -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "denlight.labels" -}}
app.kubernetes.io/name: {{ include "denlight.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "denlight.selectorLabels" -}}
app.kubernetes.io/name: {{ include "denlight.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: server
{{- end -}}

{{- define "denlight.postgresql.fullname" -}}
{{- printf "%s-postgresql" (include "denlight.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* The secret holding database-url (and the bundled database's password). */}}
{{- define "denlight.databaseSecret" -}}
{{- if .Values.database.existingSecret -}}
{{- .Values.database.existingSecret -}}
{{- else -}}
{{- printf "%s-db" (include "denlight.fullname" .) -}}
{{- end -}}
{{- end -}}

{{/* True when an install hook generates the bundled database's credentials. */}}
{{- define "denlight.generateDBSecret" -}}
{{- if and .Values.postgresql.enabled (not .Values.database.existingSecret) (not .Values.postgresql.auth.password) -}}
true
{{- end -}}
{{- end -}}

{{/* The address the apps connect to: discovery.url, or the chart's own ingress. */}}
{{- define "denlight.publicURL" -}}
{{- if .Values.discovery.url -}}
{{- .Values.discovery.url -}}
{{- else if and .Values.ingress.enabled .Values.ingress.hosts -}}
{{- printf "%s://%s" (ternary "https" "http" (not (empty .Values.ingress.tls))) (first .Values.ingress.hosts).host -}}
{{- end -}}
{{- end -}}

{{/* Seconds to keep serving on shutdown before stopping (see shutdown in values.yaml). */}}
{{- define "denlight.drainDelay" -}}
{{- if ne (toString .Values.shutdown.drainDelaySeconds) "" -}}
{{- .Values.shutdown.drainDelaySeconds -}}
{{- else if eq .Values.strategy.type "RollingUpdate" -}}
5
{{- else -}}
0
{{- end -}}
{{- end -}}

{{/*
The size to ask for on one of the chart's volumes. Many storage classes
(local-path among them) can't grow a volume, and Kubernetes refuses the
whole upgrade when a bigger size is asked of one, so when the volume
already exists on such a class, keep the size it has. Plain `helm upgrade`
can look; under Argo CD or `helm template` there's nothing to look up, so
see "Volume sizes" in docs/guide/server/kubernetes.md.
Call with (dict "ctx" $ "name" "<claim name>" "size" "<wanted size>").
*/}}
{{- define "denlight.pvcSize" -}}
{{- $size := toString .size -}}
{{- $pvc := lookup "v1" "PersistentVolumeClaim" .ctx.Release.Namespace .name -}}
{{- if $pvc -}}
{{- $live := toString (dig "spec" "resources" "requests" "storage" "" $pvc) -}}
{{- if and $live (ne $live $size) -}}
{{- $class := dig "spec" "storageClassName" "" $pvc -}}
{{- $sc := dict -}}
{{- if $class -}}
{{- $sc = lookup "storage.k8s.io/v1" "StorageClass" "" $class -}}
{{- end -}}
{{- if not (dig "allowVolumeExpansion" false ($sc | default dict)) -}}
{{- $size = $live -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- $size -}}
{{- end -}}
