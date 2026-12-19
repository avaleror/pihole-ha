#!/bin/sh
# Front door for the playbooks. Run from anywhere.
set -eu
cd "$(dirname "$0")"
export PYTHONWARNINGS=ignore
# your real inventory lives in inventory.local/ (gitignored); inventory/ is the example
INV=inventory/hosts.yml; [ -d inventory.local ] && INV=inventory.local/hosts.yml
export ANSIBLE_INVENTORY="$INV"
case "${1:-help}" in
  check)   ansible-playbook playbooks/check.yml ;;
  diff)    ansible-playbook playbooks/site.yml --check --diff ;;
  apply)   ansible-playbook playbooks/site.yml ;;
  upgrade) ansible-playbook playbooks/upgrade.yml ;;
  drill)
    printf 'This stops Pi-hole on the VIP holder for 30 s. Type yes to go on: '
    read -r a; [ "$a" = yes ] || exit 1
    ansible-playbook playbooks/drill.yml -e confirm=yes ;;
  *) echo "usage: ./ha check | diff | apply | upgrade | drill"; exit 2 ;;
esac
