# Errata — decisões e ajustes da implantação

Registro das decisões tomadas e dos ajustes feitos durante a implantação, com o motivo e o ADR relacionado.

| # | Item | Implantado | Motivo | ADR |
|---|---|---|---|---|
| 1 | Aplicação | KubeShop (escopo da Zibiska Korp), usado também como documento de demanda da PM-04 | Uma única aplicação atende as duas disciplinas | — |
| 2 | Região | `us-east-2` (Ohio) | Custo menor que São Paulo (NAT, EC2, IPv4) | — |
| 3 | Acesso administrativo | **Bastion dedicado** t3.micro; app e banco só aceitam SSH do bastion | Na primeira versão a VM da aplicação também era o bastion; separamos a superfície exposta da aplicação do caminho de administração | ADR-E2-01 |
| 4 | Credenciais da pipeline | Usuário IAM dedicado com access key em GitHub Secrets + regra SSH temporária no bastion | OIDC bloqueado pela política (SCP) da conta do curso; nenhuma chave AWS no repositório; R7 preservado | ADR-E2-02 |
| 5 | Backup | Dump lógico → S3 (opção A), retenção de 2 dias, VM só com escrita | Consistência do dump e menor privilégio (S5) | ADR-E2-03 |
| 6 | Criptografia | **CMK própria** para EBS, S3 e SSM | Correção do achado alto AVD-AWS-0132 (S6/S7) | — (registrado em `docs/seguranca.md`) |
| 7 | HTTPS | Proxy Nginx com certificado autoassinado; 80 → 301 | Sem domínio próprio; a imagem do frontend fica inalterada | — |
| 8 | Disco do banco | **Volume EBS de dados separado** (10 GB) montado em `/data/mongo` | Os pedidos sobrevivem à troca de tipo ou à recriação da VM (ACE-05, Cenário 2 da PM-04) | — |
| 9 | Tipo do bastion | t3.nano → **t3.micro** | A conta está no plano Free Tier da AWS, que recusou o t3.nano no apply (`InvalidParameterCombination`) | ADR-E2-01 |
| 10 | Publicação das imagens | Versão lida do `package.json` a cada push na `main`, sem tags Git | A tag Git `entrega-2` fica reservada para a versão final entregue | — |

## Incidentes de segurança

Nenhuma credencial, chave privada ou state foi commitado (Gitleaks no histórico completo, sem achados).
