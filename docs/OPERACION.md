# Operación y recuperación

## Comprobación diaria

```bash
ansible-playbook playbooks/verify.yml --ask-vault-pass
kubectl --kubeconfig .artifacts/kubeconfig get nodes
kubectl --kubeconfig .artifacts/kubeconfig get pods -A
```

Revisar en Grafana capacidad de nodos, PVC, errores HTTP y estado de etcd. En
Argo CD, toda aplicación debe aparecer `Synced` y `Healthy`.

## Backups

- RKE2 guarda snapshots etcd cada seis horas en S3 y conserva catorce.
- CloudNativePG ejecuta backup diario de GitLab y Harbor.
- GitLab Toolbox ejecuta su backup diario a S3.
- Velero respalda recursos y volúmenes diariamente.
- OpenBao crea un snapshot Raft diario después de ejecutar `openbao-init.yml`.

Comprobar periódicamente que los objetos recientes existen en S3; un CronJob
`Complete` sin objeto remoto no se considera un backup válido.

## Recuperación mínima

1. Restaurar el primer servidor RKE2 desde el último snapshot etcd.
2. Ejecutar `site.yml` para reconciliar paquetes, agentes y releases Helm.
3. Restaurar PostgreSQL antes de GitLab y Harbor.
4. Restaurar Gitaly y objetos GitLab; después restaurar Harbor si es necesario.
5. Restaurar OpenBao Raft, ejecutar `openbao-init.yml` para unseal y validar secretos.
6. Restaurar recursos restantes con Velero y ejecutar `verify.yml`.

No ejecutar una restauración sobre datos activos. Usar primero namespaces y
buckets temporales y documentar el RPO/RTO observado.

## Caída de nodos

- Caída del nodo 2: el control plane sigue disponible; las cargas con PVC se
  reprograman cuando lo permiten afinidad y almacenamiento.
- Caída del nodo 1: se pierde temporalmente API, Rancher y reconciliación. Los
  pods sanos del nodo 2 pueden continuar, pero no existe HA ni reprogramación.
