# Relatório de validação

Resultados das execuções reais na AWS (us-east-2). Execuções do GitHub Actions: https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions

## Critérios de aceite do escopo KubeShop

| Critério | Como foi verificado | Execução / evidência | Resultado |
|---|---|---|---|
| ACE-01 Reprodução | `infra-deploy` `apply` em ambiente vazio, criando tudo do zero | [infra-deploy #11](https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions/runs/45077290334) (também [#8](https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions/runs/44428606180), recriado após destroy) | ✅ |
| ACE-02 Duas VMs | VMs `kubeshop-app` e `kubeshop-db` (MongoDB exclusivo), além do `kubeshop-bastion` | infra-deploy #11 (outputs) | ✅ |
| ACE-03 Isolamento | `/api/health/ready` = `{"ready":true,"database":true}`; de fora, portas 27017 e 22 da VM da aplicação fechadas; VM do banco sem IP público | Teste externo em 22/11/2026 | ✅ |
| ACE-04 Aplicação | Loja em `https://<ip-app>`: catálogo com 6 produtos, pedidos criados e consultados após recarregar ("Meus pedidos") | 4 pedidos registrados em 22/11/2026 | ✅ |
| ACE-05 Persistência | Pedido preservado após `ops restart` e após troca de `app_instance_type` | — | ⏳ Pendente |
| ACE-06 CI/CD | `app-ci` publicando `kubeshop-api` e `kubeshop-frontend` `1.0.0` no GHCR; implantação pelo parâmetro `docker_tag` | [app-ci #4](https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions/runs/44428389815) + infra-deploy #11 (`/api/info` = `1.0.0`) | ✅ (atualização e rollback para outra versão ⏳) |
| ACE-07 Recuperação | `ops backup`: dump em `diario/`, SSE-KMS, expiração pela regra do bucket; a VM não lista, não lê e não apaga backups | [ops #1 (backup)](https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions/runs/45086178623) | ✅ backup · ⏳ restore-test |
| ACE-08 Administração | Logs das pipelines; Gitleaks sem achados; nenhum segredo nos logs; desativação pelo `infra-destroy` com inventário OK | [infra-destroy #1](https://github.com/gabrielatakeda/kube-shop-devs-em-crise/actions/runs/44429851007) | ✅ |
| ACE-09 Custos | Estimativa mensal e do período, com premissas e fontes | `docs/custos/estimativas.md` + AWS Pricing Calculator | ✅ |
| ACE-10 Transferência | Manual de operação com rotinas, parâmetros e falhas comuns | `docs/manual-operacao.md` | ✅ |

## Cenários da PM-04

| Cenário | Parâmetros | Verificação | Execução | Resultado |
|---|---|---|---|---|
| 1 · Criação inicial | `apply`, `dev`, `t3.micro`, `docker_tag=1.0.0` | Terraform criando os recursos; Ansible instalando pacotes, Docker e contêineres; verificação externa verde | infra-deploy #11 | ✅ |
| 2 · Atualização | `app_instance_type=t3.small`, `docker_tag=1.0.1`, `update_os=true`, `extra_packages=htop` | Plano com `~ instance_type` (sem `-/+`); `/api/info = 1.0.1`; pedido antigo preservado | — | ⏳ Pendente |
| 3 · Reexecução | Mesmos parâmetros do cenário 2 | `No changes.` no Terraform e `changed=0` no PLAY RECAP | — | ⏳ Pendente |

## Roteiro da Entrega 2

| Demo | O que mostrar | Evidência |
|---|---|---|
| D1 | `infra-deploy` com `action = plan` e os parâmetros em uso → `No changes`; outputs no resumo | Execução no dia |
| D2 | `https://<ip-app>`, pedido fictício; `curl -vk` mostrando TLS | ACE-04 |
| D3 | `ssh` no bastion, `ssh -J` para app e banco, `Permission denied (publickey)` com senha | Terminal |
| D4 | Na VM do banco, `curl -s https://ifconfig.me` = `nat_public_ip`; VM do banco sem IP público; SSH só do CIDR autorizado | Terminal + ACE-03 |
| D5 | SSM Parameter Store (segredos fora do código); relatório com achado corrigido (AVD-AWS-0132, CMK) e aceito (AVD-AWS-0104) | `docs/seguranca.md` + artefato `relatorios-iac` |
| D6 | `ops backup`: mecanismo, retenção, `aws:kms`, cópia existente; custo anual da GFS | ACE-07 + `docs/backup.md` |
| D7 | `docs/diagramas/arquitetura-ha.png` + análise de custo | `docs/alta-disponibilidade.md` |
