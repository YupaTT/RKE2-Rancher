# Arquitectura

```text
                         DNS / TLS
                            │
               ┌────────────┴────────────┐
               │ MetalLB + ingress-nginx │
               └────────────┬────────────┘
                            │
 ┌──────────────────────────┴──────────────────────────┐
 │ RKE2 test                                           │
 │                                                     │
 │ nodo 1: server + worker     nodo 2: agent + worker  │
 │ etcd/API + kube-vip         cargas de plataforma    │
 │                                                     │
 │ Rancher  GitLab  Harbor  Argo CD  OpenBao           │
 │ PostgreSQL  Redis  Prometheus  Grafana  Loki        │
 └───────────────┬───────────────────────────┬─────────┘
                 │                           │
               NFS RWX                  S3 externo
```

RKE2 conserva Canal e ingress-nginx nativos. Kube-vip entrega una dirección
estable a la API, pero no evita la caída del control plane mientras exista un
solo `server`. MetalLB anuncia la IP de Ingress en la misma red L2.

GitLab y Harbor usan clústeres PostgreSQL separados y Redis separado. NFS
almacena Gitaly, PostgreSQL, Redis, OpenBao y métricas; S3 almacena objetos,
imágenes y backups. Esta separación permite reemplazar NFS/PostgreSQL/Redis
por servicios HA sin reinstalar las aplicaciones.

Los runners no son privilegiados ni tienen permisos globales. Kaniko publica
con un robot limitado al proyecto `library`. Argo CD lee GitLab mediante un PAT
dedicado y solo sincroniza el namespace `demo-test` en el flujo inicial.

## Camino a producción

1. Incorporar un tercer servidor y promover el nodo 2 a `rke2-server` para
   obtener tres miembros etcd.
2. Poner la API detrás de un balanceador redundante.
3. Reemplazar NFS y las instancias PostgreSQL/Redis de test por servicios HA.
4. Elevar réplicas de Rancher, Argo CD, Harbor, GitLab, OpenBao y observabilidad.
5. Ejecutar pruebas de pérdida de nodo y restauración antes de aceptar tráfico.
