#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
export ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/onprem-ansible-local}"
export ANSIBLE_REMOTE_TEMP="${ANSIBLE_REMOTE_TEMP:-/tmp/onprem-ansible-remote}"

ansible-inventory --list >/dev/null
ansible-playbook --syntax-check playbooks/site.yml
ansible-playbook --syntax-check playbooks/openbao-init.yml
ansible-playbook --syntax-check playbooks/verify.yml
