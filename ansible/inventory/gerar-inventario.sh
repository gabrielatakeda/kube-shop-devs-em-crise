#!/usr/bin/env bash
# Gera ansible/inventory/hosts.yml a partir dos outputs do Terraform.
# Uso: ./gerar-inventario.sh <arquivo terraform output -json> [regiao]
# O bastion é o único host acessado direto pela internet. As VMs da aplicação
# (kubeshop-app-1, kubeshop-app-2...) e a VM do banco são acessadas pelos IPs
# privados, saltando pelo bastion. A loja é publicada pelo load balancer.
set -euo pipefail

OUTPUTS_JSON="${1:?informe o arquivo gerado por: terraform output -json}"
REGION="${2:-${AWS_REGION:-us-east-2}}"
DEST="$(cd "$(dirname "$0")" && pwd)/hosts.yml"

out() { jq -er ".${1}.value" "$OUTPUTS_JSON"; }

BASTION_IP="$(out bastion_public_ip)"
JUMP="-o ProxyCommand=\"ssh -W %h:%p -o StrictHostKeyChecking=accept-new -o BatchMode=yes ubuntu@${BASTION_IP}\""

mapfile -t APP_IPS < <(jq -er '.app_private_ips.value[]' "$OUTPUTS_JSON")
(( ${#APP_IPS[@]} > 0 )) || { echo "nenhuma VM da aplicação nos outputs" >&2; exit 1; }

APP_HOSTS=""
for i in "${!APP_IPS[@]}"; do
  APP_HOSTS+="        kubeshop-app-$((i + 1)):
          ansible_host: ${APP_IPS[$i]}
          ansible_ssh_common_args: >-
            ${JUMP}
"
done

cat > "$DEST" <<EOF
# Gerado por gerar-inventario.sh. Não versionar.
all:
  vars:
    ansible_user: ubuntu
    aws_region: ${REGION}
    kubeshop_env: $(out environment)
    bastion_public_ip: ${BASTION_IP}
    app_public_ip: $(out app_public_ip)
    db_private_ip: $(out db_private_ip)
    backup_bucket: $(out backup_bucket)
    db_data_volume_id: $(out db_data_volume_id)
    ssm_parameter_prefix: $(out ssm_parameter_prefix)
  children:
    bastion:
      hosts:
        kubeshop-bastion:
          ansible_host: ${BASTION_IP}
    app:
      hosts:
${APP_HOSTS%$'\n'}
    db:
      hosts:
        kubeshop-db:
          ansible_host: $(out db_private_ip)
          ansible_ssh_common_args: >-
            ${JUMP}
EOF

echo "Inventário gerado em ${DEST} (${#APP_IPS[@]} VM(s) da aplicação)"
