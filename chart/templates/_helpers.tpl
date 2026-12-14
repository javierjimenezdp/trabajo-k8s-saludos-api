{{/* El Deployment y el Service comparten el selector para dirigir tráfico a esta instancia. */}}
{{- define "saludos.selector" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/* CI fija un digest inmutable en demo. La etiqueta permite cargar una imagen local en kind. */}}
{{- define "saludos.image" -}}
{{- if .Values.image.digest -}}
{{ .Values.image.repository }}@{{ .Values.image.digest }}
{{- else -}}
{{ .Values.image.repository }}:{{ .Values.image.tag }}
{{- end -}}
{{- end -}}
