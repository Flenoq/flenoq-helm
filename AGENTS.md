# Flenoq Helm

Lee `../../AGENTS.md` y `../../internal-docs/SRS.md`.

## Responsabilidad
Charts Helm y ejemplos de instalación de Flenoq en Kubernetes.

## Reglas
- Separar API y worker del mismo backend; configurar imágenes y recursos explícitamente.
- Referenciar Secrets existentes para credenciales; nunca incluir secretos reales en values o plantillas.
- Documentar PostgreSQL externo, OIDC, migraciones, backups y configuración de ingress.
- Añadir probes, límites y contexto de seguridad cuando sea compatible.
- Validar charts con `helm lint`, `helm template` y pruebas de instalación desechables cuando existan charts.
- No ejecutar instalaciones ni upgrades sobre clústeres reales sin autorización.
