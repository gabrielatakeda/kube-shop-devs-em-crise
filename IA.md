# Uso de IA

## Entrega 2 / PM-04 (novembro de 2026)

**Ferramenta:** Claude (Anthropic), via Claude Code, como assistente de engenharia.

| Atividade | Uso de IA | Trabalho do grupo |
|---|---|---|
| Terraform (`bootstrap/`, `infra/`) | Conferencia e correção do código a partir dos requisitos | Revisão, execução do bootstrap, aplicação e destruição pela pipeline, ajustes a partir dos erros reais |
| Ansible (`ansible/`) | Conferencia e correção playbook de operação | Execução pela pipeline nas VMs, validação da aplicação e do backup |
| Pipelines (`.github/workflows/`) | Elaboração dos workflows | Configuração das variáveis e secrets, execuções e correção das falhas encontradas |
| Achados de segurança | Execução de Trivy/Checkov, proposta de correção (CMK) e de justificativas para os aceites | Revisão das decisões registradas em `docs/seguranca.md` |
| Documentação (`docs/`) | Redação de segurança, HA, backup, custos, ADRs e manual | Revisão do conteúdo e montagem da estimativa na AWS Pricing Calculator |
| Diagnóstico | Leitura dos logs das execuções e correção dos arquivos | Execução dos testes e coleta das evidências |

## Validações feitas

`terraform validate`/`fmt`, Trivy, Checkov, Gitleaks, ansible-lint (perfil production), actionlint, `docker compose config`, `nginx -t`, `sshd -t`, teste de backup/restore com MongoDB 8.0.17 local e execuções reais na AWS pela pipeline (deploy, backup, destroy).

