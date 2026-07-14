# RKE2 Rancher Platform

[![Ansible](https://img.shields.io/badge/Ansible-Automation-EE0000?logo=ansible&logoColor=white)](https://www.ansible.com/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-RKE2-326CE5?logo=kubernetes&logoColor=white)](https://docs.rke2.io/)
[![Rancher](https://img.shields.io/badge/Rancher-Management-0075A8?logo=rancher&logoColor=white)](https://www.rancher.com/)
[![GitLab](https://img.shields.io/badge/GitLab-CE-FC6D26?logo=gitlab&logoColor=white)](https://about.gitlab.com/)
[![Argo CD](https://img.shields.io/badge/Argo_CD-GitOps-EF7B4D?logo=argo&logoColor=white)](https://argo-cd.readthedocs.io/)
[![Harbor](https://img.shields.io/badge/Harbor-Registry-60B932)](https://goharbor.io/)
[![OpenBao](https://img.shields.io/badge/OpenBao-Secrets-2E8B57)](https://openbao.org/)
[![Grafana](https://img.shields.io/badge/Grafana-Observability-F46800?logo=grafana&logoColor=white)](https://grafana.com/)

Plataforma Kubernetes on-premise de test.

Bootstrap reproducible de dos servidores Ubuntu 24.04 con RKE2, Rancher,
GitLab CE, Harbor, Argo CD, OpenBao, observabilidad y backups.
OpenBao se instala desde su chart oficial como gestor central de secretos de
esta arquitectura.

## Tecnologías

| Capa | Componentes |
| --- | --- |
| Automatización | Ansible |
| Kubernetes | RKE2, kube-vip, MetalLB, ingress-nginx, cert-manager |
| Plataforma | Rancher, GitLab CE, Harbor, Argo CD, OpenBao |
| Datos | CloudNativePG, PostgreSQL, Redis, NFS CSI, S3 |
| Observabilidad | Prometheus, Grafana, Loki, Alloy |
| Recuperación | snapshots etcd y Raft, backups CNPG, Velero |

> Dos servidores no forman una plataforma de alta disponibilidad. El nodo de
> control es un punto único de fallo hasta incorporar un tercer servidor RKE2.

## Requisitos

- Dos servidores en la misma subred, cada uno con 16 vCPU, 64 GB RAM y 200 GB
  libres como mínimo.
- IP estática por nodo, una VIP para la API y un rango libre para MetalLB.
- NFSv4, almacenamiento S3 compatible, DNS y certificado wildcard confiable.
- Estación de control con Python 3, SSH, Git y acceso HTTPS a Internet.

Los registros `api`, `rancher`, `argocd`, `gitlab`, `harbor`, `openbao`,
`grafana` y `demo` deben existir antes del bootstrap. `api` apunta a
`api_vip`; los demás apuntan a `ingress_ip`.

## Preparación

```bash
cd onprem-test-platform
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
ansible-galaxy collection install -r requirements.yml
cp inventories/test/group_vars/vault.yml.example inventories/test/group_vars/vault.yml
```

Editar:

- `inventories/test/hosts.yml`: IP SSH, usuario e interfaz de la VIP.
- `inventories/test/group_vars/all.yml`: red, DNS, NFS, S3 y tamaños.
- `inventories/test/group_vars/vault.yml`: credenciales y certificado.

Después cifrar los secretos:

```bash
ansible-vault encrypt inventories/test/group_vars/vault.yml
```

## Instalación

```bash
ansible-playbook playbooks/site.yml --ask-vault-pass
```

El playbook valida primero sistema operativo, capacidad y valores de ejemplo.
Luego instala en orden RKE2, red, almacenamiento, datos y plataforma. Al final
crea `platform/demo-app` en GitLab, configura un robot de Harbor y entrega el
manifiesto demo a Argo CD.

OpenBao necesita una inicialización explícita para no almacenar claves de unseal
sin cifrar:

```bash
export ANSIBLE_VAULT_PASSWORD_FILE=/ruta/segura/vault-password
ansible-playbook playbooks/openbao-init.yml
ansible-playbook playbooks/verify.yml --ask-vault-pass
```

Las claves de recuperación quedan cifradas en `.artifacts/openbao-init.yml`.
Copiar ese archivo a custodia offline; `.artifacts/` nunca se versiona.

## Resultado

- API Kubernetes: `https://<api_fqdn>:6443`
- Rancher, Argo CD, GitLab, Harbor, OpenBao y Grafana en sus subdominios HTTPS.
- Pipeline GitLab no privilegiado que construye con Kaniko, publica en Harbor
  y despliega `demo` mediante Argo CD.
- Backups programados de etcd, PostgreSQL, GitLab, OpenBao y recursos del clúster.

La contraseña inicial de Argo CD se consulta una sola vez con:

```bash
kubectl --kubeconfig .artifacts/kubeconfig -n argocd \
  get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d
```

Consulta [arquitectura](docs/ARQUITECTURA.md) y
[operación y recuperación](docs/OPERACION.md) antes de usar la plataforma.
