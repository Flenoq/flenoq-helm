{{- define "flenoq.validateIntegrations" -}}
{{- if .Values.assetsS3.enabled -}}
{{- $s := .Values.assetsS3 -}}
{{- if or (empty $s.endpoint) (empty $s.bucket) (empty $s.credentialsSecret) (empty $s.accessKeyKey) (empty $s.secretKeyKey) -}}
{{- fail "assetsS3 requires endpoint, bucket and existing credentialsSecret with keys" -}}
{{- end -}}
{{- $scheme := "^https://[^/@?# ]+/?$" -}}
{{- if $s.allowHttp -}}{{- $scheme = "^https?://[^/@?# ]+/?$" -}}{{- end -}}
{{- if or (not (regexMatch $scheme $s.endpoint)) (and $s.publicEndpoint (not (regexMatch $scheme $s.publicEndpoint))) -}}
{{- fail "assetsS3 endpoints must be HTTPS origins without credentials, paths or query (HTTP requires allowHttp)" -}}
{{- end -}}
{{- end -}}
{{- if .Values.systemMail.enabled -}}
{{- $s := .Values.systemMail -}}
{{- if or (empty $s.host) (empty $s.from) (lt (int $s.port) 1) (gt (int $s.port) 65535) (not (has $s.tls (list "starttls" "implicit"))) -}}
{{- fail "systemMail requires host, from, valid port and tls starttls or implicit" -}}
{{- end -}}
{{- if and $s.authSecret (or (empty $s.usernameKey) (empty $s.passwordKey)) -}}
{{- fail "systemMail authSecret requires usernameKey and passwordKey" -}}
{{- end -}}
{{- if and $s.templates.configMap (empty $s.templates.key) -}}
{{- fail "systemMail templates requires a ConfigMap key" -}}
{{- end -}}
{{- end -}}
{{- if .Values.smtpBridge.enabled -}}
{{- $s := .Values.smtpBridge -}}
{{- if or (empty $s.tlsSecret) (empty $s.certKey) (empty $s.privateKeyKey) (eq $s.certKey $s.privateKeyKey) (lt (int $s.port) 1024) (gt (int $s.port) 65535) -}}
{{- fail "smtpBridge requires an existing TLS secret, distinct key names and an unprivileged port" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "flenoq.s3Env" -}}
{{- if .Values.assetsS3.enabled }}
{{- $s := .Values.assetsS3 }}
- name: FLENOQ_S3_ENDPOINT
  value: {{ $s.endpoint | quote }}
- name: FLENOQ_S3_PUBLIC_ENDPOINT
  value: {{ $s.publicEndpoint | quote }}
- name: FLENOQ_S3_REGION
  value: {{ $s.region | quote }}
- name: FLENOQ_S3_BUCKET
  value: {{ $s.bucket | quote }}
- name: FLENOQ_S3_ACCESS_KEY
  valueFrom:
    secretKeyRef: {name: {{ $s.credentialsSecret | quote }}, key: {{ $s.accessKeyKey | quote }}}
- name: FLENOQ_S3_SECRET_KEY
  valueFrom:
    secretKeyRef: {name: {{ $s.credentialsSecret | quote }}, key: {{ $s.secretKeyKey | quote }}}
{{- end }}
{{- end -}}

{{- define "flenoq.systemMailEnv" -}}
{{- if .Values.systemMail.enabled }}
{{- $s := .Values.systemMail }}
- name: FLENOQ_SYSTEM_SMTP_HOST
  value: {{ $s.host | quote }}
- name: FLENOQ_SYSTEM_SMTP_PORT
  value: {{ $s.port | quote }}
- name: FLENOQ_SYSTEM_SMTP_TLS
  value: {{ $s.tls | quote }}
- name: FLENOQ_SYSTEM_SMTP_FROM
  value: {{ $s.from | quote }}
{{- if $s.authSecret }}
- name: FLENOQ_SYSTEM_SMTP_USERNAME
  valueFrom:
    secretKeyRef: {name: {{ $s.authSecret | quote }}, key: {{ $s.usernameKey | quote }}}
- name: FLENOQ_SYSTEM_SMTP_PASSWORD
  valueFrom:
    secretKeyRef: {name: {{ $s.authSecret | quote }}, key: {{ $s.passwordKey | quote }}}
{{- end }}
{{- if $s.templates.configMap }}
- name: FLENOQ_SYSTEM_MAIL_TEMPLATES_FILE
  value: /etc/flenoq/system-mail/templates.json
{{- end }}
{{- end }}
{{- end -}}

{{- define "flenoq.mailMount" -}}
{{- if and .Values.systemMail.enabled .Values.systemMail.templates.configMap }}
- name: system-mail-templates
  mountPath: /etc/flenoq/system-mail
  readOnly: true
{{- end }}
{{- end -}}

{{- define "flenoq.mailVolume" -}}
{{- if and .Values.systemMail.enabled .Values.systemMail.templates.configMap }}
- name: system-mail-templates
  configMap:
    name: {{ .Values.systemMail.templates.configMap | quote }}
    items:
      - key: {{ .Values.systemMail.templates.key | quote }}
        path: templates.json
{{- end }}
{{- end -}}
