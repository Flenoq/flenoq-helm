# Flenoq Helm — inicial
El único Ingress opcional apunta al dashboard. El dashboard (Bun) sirve la UI y
hace proxy de /v1, /auth y /health al Service ClusterIP del servidor. El worker
consume PostgreSQL directamente; no necesita Ingress ni HTTP público.

Configurar publicUrl como origen HTTPS exacto y el host de ingress en consonancia.
Los Secrets existentes contienen variables de entorno: apiSecret incluye
FLENOQ_SYSTEM_DSN y claves de cifrado; workerSecret incluye su DSN de sistema,
FLENOQ_PROVISIONER_DSN y claves de cifrado. OIDC es opcional; si se configura,
registrar publicUrl + /auth/callback. No incluir secretos en values.

Antes de instalar o actualizar, aplicar migraciones de sistema y permisos
(ops/system-grants.sql del servidor) con los roles correspondientes; migrar
también workspaces existentes. PostgreSQL, TLS, backups y políticas de red
son responsabilidad del operador. Este chart no crea ni publica PostgreSQL.
La NetworkPolicy limita el acceso entrante al servidor al dashboard del mismo
namespace si el CNI admite NetworkPolicy. El worker no expone un Service.

Validar sin instalar:
```sh
helm lint charts/flenoq
helm template demo charts/flenoq --set ingress.enabled=true
```

## Integraciones opcionales

Deshabilitadas por defecto. Consulta `tests/integrations.yaml` para un ejemplo
de referencias a recursos **existentes** en el mismo namespace. No introduzcas
credenciales en values: Helm conserva los valores del release.

- `assetsS3`: configura endpoint, bucket, región y Secret con las claves
  `access-key` y `secret-key` (nombres configurables). Solo el servidor API
  recibe estas credenciales. `publicEndpoint` es el origen accesible para
  las URLs firmadas; si se omite se usa `endpoint`. Se exige HTTPS salvo
  `allowHttp: true`, solo recomendable para entornos aislados.
- `systemMail`: configura SMTP de plataforma en API y worker. TLS admite
  `starttls` o `implicit`. `authSecret` referencia un Secret con
  `username` y `password` (claves configurables); si se omite no se añaden
  credenciales. `templates.configMap` monta el JSON de plantillas como
  archivo de solo lectura. Sin ConfigMap se usan las plantillas integradas.
- `smtpBridge`: habilita STARTTLS en los workers y un Service **ClusterIP**.
  `tlsSecret` debe contener certificado y clave privada (`tls.crt` y
  `tls.key` por defecto). No crea Ingress ni expone SMTP públicamente.
  `allowedFrom` acepta peers explícitos de NetworkPolicy; vacío deniega
  todo ingreso al worker. Restringe por namespace y pod cuando sea posible.
  El cliente debe validar el certificado y autenticarse tras STARTTLS con
  usuario `TENANT_UUID/WORKSPACE_UUID` y contraseña igual a una API key del
  workspace con `messages:send`. Comprueba que el CNI aplique NetworkPolicy: otras políticas
  que seleccionen los mismos pods pueden ampliar el acceso.

No dupliques estas variables en los Secrets `apiSecret` y `workerSecret`:
las variables declaradas por el chart prevalecen sobre `envFrom`, pero las
variables omitidas por desactivación podrían seguir llegando desde esos Secrets.
Reinicia API y worker tras cambiar plantillas, credenciales o certificados;
el proceso lee su configuración al arrancar. La rotación TLS requiere que
el certificado cubra el DNS utilizado por los clientes.

Validación sin clúster (requiere Helm 3):

```sh
tests/integrations.sh
helm template demo charts/flenoq -f tests/integrations.yaml
```
