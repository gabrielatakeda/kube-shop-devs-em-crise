# ---------------------------------------------------------------- Load balancer
# Network Load Balancer público na frente das VMs da aplicação.
# - Encaminha TCP 443 e 80 sem terminar o TLS: o proxy Nginx de cada VM
#   continua responsável pelo HTTPS e pelo redirecionamento 80 -> 443 (S3).
# - IP fixo (EIP) = URL da loja. As VMs ficam na sub-rede privada.
# - Health check HTTPS em /api/health/ready: uma VM só recebe tráfego quando a
#   API responde e alcança o MongoDB. Se uma VM cair, a outra continua atendendo.
# - Uma zona de disponibilidade (como o restante da arquitetura implantada);
#   a proposta de HA com duas zonas está em docs/alta-disponibilidade.md.

resource "aws_eip" "lb" {
  #checkov:skip=CKV2_AWS_19:O EIP fica associado ao load balancer (subnet_mapping), nao a uma VM.
  domain = "vpc"
  tags   = { Name = "${local.name}-eip-lb" }

  depends_on = [aws_internet_gateway.main]
}

# ACEITO (AVD-AWS-0053): a loja é pública por definição; só 80/443 são publicados.
#trivy:ignore:AVD-AWS-0053
resource "aws_lb" "app" {
  #checkov:skip=CKV_AWS_91:Logs de acesso do NLB geram custo de S3; os logs da aplicacao ficam no proxy de cada VM (ops logs).
  #checkov:skip=CKV_AWS_150:Protecao contra exclusao impediria o infra-destroy (desativacao exigida pelo escopo).
  #checkov:skip=CKV2_AWS_28:WAF so se aplica a Application Load Balancer; este e um NLB (TCP).
  #checkov:skip=CKV2_AWS_20:NLB repassa TCP sem ler HTTP; o redirecionamento 80 -> 443 e feito pelo proxy de cada VM (S3).
  name                             = "${local.name}-nlb"
  load_balancer_type               = "network"
  internal                         = false
  enable_cross_zone_load_balancing = true

  subnet_mapping {
    subnet_id     = aws_subnet.public.id
    allocation_id = aws_eip.lb.id
  }

  tags = { Name = "${local.name}-nlb" }
}

locals {
  # Porta publicada => nome curto do target group.
  lb_ports = { https = 443, http = 80 }
}

resource "aws_lb_target_group" "app" {
  for_each = local.lb_ports

  name        = "${local.name}-tg-${each.key}"
  port        = each.value
  protocol    = "TCP"
  target_type = "instance"
  vpc_id      = aws_vpc.main.id

  # Troca rápida de VM fora do ar (padrão seria 300 s).
  deregistration_delay = 30

  # Os dois target groups usam a mesma verificação: a API pronta em HTTPS.
  health_check {
    protocol            = "HTTPS"
    port                = "443"
    path                = "/api/health/ready"
    matcher             = "200"
    interval            = 10
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = { Name = "${local.name}-tg-${each.key}" }
}

resource "aws_lb_listener" "app" {
  #checkov:skip=CKV_AWS_2:Listener TCP de proposito - o TLS termina no proxy de cada VM (S3).
  #checkov:skip=CKV_AWS_103:Listener TCP de proposito - a versao minima de TLS e definida no proxy de cada VM.
  for_each = local.lb_ports

  load_balancer_arn = aws_lb.app.arn
  port              = each.value
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app[each.key].arn
  }
}

resource "aws_lb_target_group_attachment" "app" {
  # Uma entrada por (porta, VM): "https-0", "https-1", "http-0"...
  for_each = {
    for pair in setproduct(keys(local.lb_ports), range(var.app_count)) :
    "${pair[0]}-${pair[1]}" => { port = pair[0], vm = pair[1] }
  }

  target_group_arn = aws_lb_target_group.app[each.value.port].arn
  target_id        = aws_instance.app[each.value.vm].id
  port             = local.lb_ports[each.value.port]
}

# ---------------------------------------------------------------- Certificado TLS
# Um único certificado autoassinado para o IP do load balancer, usado por todas
# as VMs: o navegador vê o mesmo certificado, qualquer que seja a VM que responda.
# Fica no SSM como os demais segredos (S4); o Ansible grava nas VMs com 0600.
resource "tls_private_key" "app" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "app" {
  private_key_pem       = tls_private_key.app.private_key_pem
  validity_period_hours = 24 * 365
  ip_addresses          = [aws_eip.lb.public_ip]
  allowed_uses          = ["digital_signature", "key_encipherment", "server_auth"]

  subject {
    organization = "Zibiska Korp"
    common_name  = aws_eip.lb.public_ip
  }
}

resource "aws_ssm_parameter" "tls" {
  for_each = {
    tls-key  = tls_private_key.app.private_key_pem
    tls-cert = tls_self_signed_cert.app.cert_pem
  }

  name        = "/${var.project}/${var.environment}/${each.key}"
  description = "Certificado TLS autoassinado da loja (${each.key})"
  type        = "SecureString"
  value       = each.value
  key_id      = aws_kms_key.main.arn
}
