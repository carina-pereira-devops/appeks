# EKS com Observabilidade - Terraform + Prometheus + Grafana

![AWS](https://img.shields.io/badge/AWS-EKS-orange)
![Terraform](https://img.shields.io/badge/Terraform-v1.5.7-blue)
![Kubernetes](https://img.shields.io/badge/Kubernetes-v1.28-blue)
![Python](https://img.shields.io/badge/Python-3.9-green)
![License](https://img.shields.io/badge/License-MIT-yellow)

Implementação completa de um cluster Amazon EKS com observabilidade avançada usando Terraform, incluindo aplicação Python instrumentada, stack Prometheus/Grafana e CI/CD automatizado.

## Índice

- [Visão Geral](#visão-geral)
- [Arquitetura](#arquitetura)
- [Pré-requisitos](#pré-requisitos)
- [Guia de Instalação](#guia-de-instalação)
- [Configuração](#configuração)
- [Deploy Automatizado](#deploy-automatizado)
- [Testando a Aplicação](#testando-a-aplicação)
- [Observabilidade](#observabilidade)
- [Troubleshooting](#troubleshooting)
- [Contribuição](#contribuição)

## Visão Geral

Este projeto demonstra uma implementação production-ready de:

- **Infraestrutura como Código**: Terraform modularizado para AWS EKS
- **Observabilidade Completa**: Prometheus + Grafana + AlertManager  
- **Aplicação Instrumentada**: API Python Flask com métricas customizadas
- **CI/CD Automatizado**: GitHub Actions para build e deploy
- **Load Balancing**: AWS Application Load Balancer Controller
- **Segurança**: RBAC, Security Groups e encryption

### Componentes Principais

| Componente | Tecnologia | Propósito |
|------------|------------|-----------|
| **Orquestração** | Amazon EKS | Cluster Kubernetes gerenciado |
| **Infraestrutura** | Terraform | Infrastructure as Code |
| **Aplicação** | Python Flask | API REST com métricas |
| **Observabilidade** | Prometheus/Grafana | Monitoramento e alertas |
| **CI/CD** | GitHub Actions | Automação de deploy |
| **Registry** | Amazon ECR | Registro de containers |

## Arquitetura

```
┌─────────────────────────────────────────────────────────────────┐
│                          AWS Cloud (us-east-1)                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                    VPC (10.0.0.0/16)                       │ │
│  │                                                             │ │
│  │  ┌─────────────────┐         ┌─────────────────┐            │ │
│  │  │  Public Subnets │         │ Private Subnets │            │ │
│  │  │  ┌─────────────┐│         │ ┌─────────────┐ │            │ │
│  │  │  │     ALB     ││         │ │ EKS Cluster │ │            │ │
│  │  │  │             ││         │ │             │ │            │ │
│  │  │  │  Port 8000  ││────────▶│ │ Python App  │ │            │ │
│  │  │  │  Port 9090  ││         │ │ Prometheus  │ │            │ │
│  │  │  │  Port 3000  ││         │ │ Grafana     │ │            │ │
│  │  │  └─────────────┘│         │ │ AlertMgr    │ │            │ │
│  │  │                 │         │ └─────────────┘ │            │ │
│  │  │  ┌─────────────┐│         │                 │            │ │
│  │  │  │ NAT Gateway ││         │                 │            │ │
│  │  │  └─────────────┘│         │                 │            │ │
│  │  └─────────────────┘         └─────────────────┘            │ │
│  └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│  ┌─────────────────┐    ┌─────────────────┐                    │
│  │   Amazon ECR    │    │  GitHub Actions │                    │
│  │                 │◀───│      CI/CD      │                    │
│  └─────────────────┘    └─────────────────┘                    │
└─────────────────────────────────────────────────────────────────┘
```

Para visualização detalhada, abra `architecture-diagram.drawio` no [draw.io](https://app.diagrams.net/).

## Pré-requisitos

### Ferramentas Necessárias

```bash
# Verificar versões instaladas
aws --version          # >= 2.0
terraform --version    # >= 1.5.7
kubectl version        # >= 1.28
docker --version       # >= 20.0
git --version          # >= 2.0
```

### Permissões AWS

Sua conta AWS precisa das seguintes permissões:
- **EKS**: Criar clusters e node groups
- **EC2**: Criar VPC, subnets, security groups, instâncias
- **IAM**: Criar roles e policies
- **ECR**: Criar repositórios
- **ELB**: Criar load balancers

## Guia de Instalação

### Opção 1: Deploy Automatizado (Recomendado)

**Para Linux/macOS:**
```bash
git clone https://github.com/peddepri/appeks.git
cd appeks
chmod +x deploy.sh
./deploy.sh deploy-all
```

**Para Windows:**
```powershell
git clone https://github.com/peddepri/appeks.git
cd appeks
.\deploy.ps1 deploy-all
```

### Opção 2: Deploy Manual Passo a Passo

#### Passo 1: Configurar Credenciais AWS

```bash
# Configurar AWS CLI
aws configure
```
Inserir:
- **Access Key ID**: Sua chave de acesso
- **Secret Access Key**: Sua chave secreta  
- **Default region**: `us-east-1`
- **Default output format**: `json`

Verificar configuração:
```bash
aws sts get-caller-identity
```

#### Passo 2: Clonar e Configurar o Projeto

```bash
# Clonar repositório
git clone https://github.com/peddepri/appeks.git
cd appeks

# Verificar estrutura
ls -la
```

#### Passo 3: Configurar Variáveis do Terraform

Editar `iac_eks/terraform.tfvars`:
```hcl
project_name = "ekspp"
cidr_block   = "10.0.0.0/16"

tags = {
  Environment = "test"
  Project     = "ekspp"
  Owner       = "seu-nome"
  CreatedBy   = "terraform"
}
```

#### Passo 4: Deploy da Infraestrutura

```bash
cd iac_eks

# Inicializar Terraform
terraform init

# Validar configuração
terraform validate

# Planejar mudanças
terraform plan -out=tfplan

# Aplicar infraestrutura (demora ~15-20 min)
terraform apply tfplan
```

#### Passo 5: Configurar kubectl

```bash
# Atualizar kubeconfig
aws eks update-kubeconfig --name ekspp-cluster --region us-east-1

# Verificar conexão
kubectl get nodes
kubectl get pods -A
```

#### Passo 6: Deploy da Aplicação

```bash
# Voltar ao diretório raiz
cd ..

# Obter Account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "Account ID: $ACCOUNT_ID"

# Build e push da imagem
docker build -t $ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/dvps:latest .

# Login no ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com

# Push da imagem
docker push $ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/dvps:latest

# Deploy no Kubernetes
kubectl apply -f infra_artefatos/app/
```

#### Passo 7: Verificar Deploy

```bash
# Verificar pods
kubectl get pods -n app

# Verificar services
kubectl get svc -n app

# Aguardar Load Balancer provisionar (5-10 min)
kubectl get svc -n app -w
```

## Configuração

### Configuração do CI/CD

1. **Configurar Secrets no GitHub**:
   - Vá em Settings > Secrets and variables > Actions
   - Adicione:
     - `AWS_ACCESS_KEY_ID`
     - `AWS_SECRET_ACCESS_KEY`

2. **Triggers do Pipeline**:
   - **Push para main**: Deploy completo
   - **Push para branches**: Apenas testes
   - **Commit com [deploy-infra]**: Deploy de infraestrutura

### Variáveis de Ambiente

Criar arquivo `.env.local` (não commitado):
```bash
AWS_ACCOUNT_ID=123456789012
AWS_REGION=us-east-1
CLUSTER_NAME=ekspp-cluster
```

## Deploy Automatizado

### Via Scripts

```bash
# Deploy completo
./deploy.sh deploy-all

# Apenas infraestrutura
./deploy.sh deploy-infra

# Apenas aplicação
./deploy.sh deploy-app

# Status do ambiente
./deploy.sh status
```

### Via CI/CD

```bash
# Trigger manual do pipeline
git commit --allow-empty -m "Deploy infrastructure [deploy-infra]"
git push origin main
```

## Testando a Aplicação

### Passo 1: Obter Endpoints

```bash
# Aguardar Load Balancer estar pronto
kubectl get svc -n app python-service

# Obter URL da aplicação
export API_URL=$(kubectl get svc -n app python-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "API URL: http://$API_URL:8000"

# Se o campo estiver vazio, aguarde alguns minutos
```

### Passo 2: Testes da API

#### Health Check
```bash
# Verificar se a aplicação está respondendo
curl -v http://$API_URL:8000/

# Resposta esperada: {"status": "healthy", "timestamp": "..."}
```

#### Criar Comentários
```bash
# Comentários para conteúdo 1
curl -X POST http://$API_URL:8000/api/comment/new \
  -H 'Content-Type: application/json' \
  -d '{"email":"alice@test.com","comment":"Primeiro comentário de teste!","content_id":1}'

curl -X POST http://$API_URL:8000/api/comment/new \
  -H 'Content-Type: application/json' \
  -d '{"email":"bob@test.com","comment":"Concordo totalmente com Alice","content_id":1}'

# Comentários para conteúdo 2  
curl -X POST http://$API_URL:8000/api/comment/new \
  -H 'Content-Type: application/json' \
  -d '{"email":"charlie@test.com","comment":"Interessante perspectiva sobre o tópico","content_id":2}'

curl -X POST http://$API_URL:8000/api/comment/new \
  -H 'Content-Type: application/json' \
  -d '{"email":"diana@test.com","comment":"Preciso estudar mais sobre isso","content_id":2}'
```

#### Listar Comentários
```bash
# Listar comentários do conteúdo 1
curl http://$API_URL:8000/api/comment/list/1

# Listar comentários do conteúdo 2
curl http://$API_URL:8000/api/comment/list/2

# Resposta esperada: JSON array com comentários
```

#### Verificar Métricas
```bash
# Métricas Prometheus da aplicação
curl http://$API_URL:7000/metrics

# Buscar por métricas específicas
curl -s http://$API_URL:7000/metrics | grep app_requests_total
curl -s http://$API_URL:7000/metrics | grep app_comments_total
```

### Passo 3: Teste de Carga (Opcional)

```bash
# Instalar hey (ferramenta de teste de carga)
# Linux: sudo apt install hey
# macOS: brew install hey
# Windows: scoop install hey

# Teste de carga básico
hey -n 100 -c 5 -m POST \
  -H "Content-Type: application/json" \
  -d '{"email":"load@test.com","comment":"Load test comment","content_id":999}' \
  http://$API_URL:8000/api/comment/new

# Verificar se métricas aumentaram
curl -s http://$API_URL:7000/metrics | grep app_requests_total
```

## Observabilidade

### Passo 1: Acessar Dashboards

#### Prometheus
```bash
# Obter URL do Prometheus
PROM_URL=$(kubectl get svc -n observability prometheus-stack-kube-prom-prometheus -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Prometheus: http://$PROM_URL:9090"

# Abrir no navegador e verificar:
# - Status > Targets (verificar se python-service está UP)
# - Graph > Query: app_requests_total
```

#### Grafana
```bash
# Obter URL do Grafana
GRAF_URL=$(kubectl get svc -n observability prometheus-stack-grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Grafana: http://$GRAF_URL:3000"

# Obter senha do admin
echo "Senha do admin:"
kubectl get secret -n observability prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 -d
echo ""
```

**Login no Grafana:**
- **URL**: Usar URL obtida acima
- **Usuário**: `admin`
- **Senha**: Usar comando acima ou `admin123` (padrão)

**Dashboards Disponíveis:**
1. **General > Home**: Overview geral
2. **Python Application Metrics**: Métricas da nossa aplicação
3. **Kubernetes / Compute Resources / Cluster**: Recursos do cluster
4. **Node Exporter / Nodes**: Métricas detalhadas dos nodes

#### AlertManager
```bash
# Obter URL do AlertManager
ALERT_URL=$(kubectl get svc -n observability prometheus-stack-kube-prom-alertmanager -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "AlertManager: http://$ALERT_URL:9093"
```

### Passo 2: Verificar Métricas

#### No Prometheus (http://prometheus-url:9090)

**Queries Úteis:**
```promql
# Total de requisições
app_requests_total

# Taxa de requisições por segundo
rate(app_requests_total[5m])

# Latência P95
histogram_quantile(0.95, rate(app_request_duration_seconds_bucket[5m]))

# Total de comentários por content_id
app_comments_total

# Uso de CPU dos pods
rate(container_cpu_usage_seconds_total[5m])
```

#### No Grafana (http://grafana-url:3000)

1. **Dashboard "Python Application Metrics"**:
   - Requisições por segundo
   - Duração das requisições
   - Total de comentários
   - Status codes

2. **Dashboard "Kubernetes Cluster"**:
   - CPU/Memory usage
   - Network I/O
   - Storage usage

### Métricas Disponíveis

#### Métricas da Aplicação
- `app_requests_total`: Total de requisições por método/endpoint/status
- `app_request_duration_seconds`: Duração das requisições (histograma)
- `app_comments_total`: Total de comentários por content_id
- `app_active_connections`: Conexões ativas no momento

#### Alertas Configurados

| Alerta | Condição | Severidade |
|--------|----------|------------|
| **PythonAppHighErrorRate** | Taxa de erro > 5% por 5min | Critical |
| **PythonAppHighLatency** | P95 > 1s por 5min | Warning |
| **PythonAppDown** | App indisponível > 1min | Critical |
| **KubernetesNodeNotReady** | Node não ready > 5min | Critical |
| **KubernetesPodCrashLooping** | Pod reiniciando > 3x/15min | Warning |

## Troubleshooting

### Problemas Comuns e Soluções

#### 1. Pods não iniciam
```bash
# Verificar status dos pods
kubectl get pods -n app
kubectl describe pod <pod-name> -n app
kubectl logs <pod-name> -n app

# Verificar recursos disponíveis
kubectl top nodes
kubectl describe node <node-name>

# Solução comum: Aguardar nodes estarem prontos
kubectl get nodes
```

#### 2. Load Balancer não responde
```bash
# Verificar service
kubectl get svc -n app
kubectl describe svc python-service -n app

# Aguardar provisionamento (pode demorar 5-10 min)
kubectl get svc -n app -w

# Verificar security groups (AWS Console)
# Portas necessárias: 8000, 7000, 9090, 3000
```

#### 3. Métricas não aparecem no Prometheus
```bash
# Verificar ServiceMonitor
kubectl get servicemonitor -n app
kubectl describe servicemonitor python-service-monitor -n app

# Verificar se aplicação está expondo métricas
kubectl port-forward svc/python-service 7000:7000 -n app
curl localhost:7000/metrics

# Verificar targets no Prometheus
# Acessar: http://<prometheus-url>:9090/targets
```

#### 4. Erro de autenticação no EKS
```bash
# Reconfigurar kubectl
aws eks update-kubeconfig --name ekspp-cluster --region us-east-1

# Verificar permissões
kubectl auth can-i get pods --all-namespaces

# Se falhar, verificar IAM roles e policies
```

#### 5. Terraform apply falha
```bash
# Verificar estado atual
terraform state list
terraform refresh

# Limpar locks (se necessário)
terraform force-unlock <lock-id>

# Planejar novamente
terraform plan
```

#### 6. Build da imagem Docker falha
```bash
# Verificar se Docker está rodando
docker version

# Limpar cache do Docker
docker system prune -f

# Build com mais detalhes
docker build -t test:latest . --no-cache --progress=plain
```

### Comandos Úteis para Diagnóstico

```bash
# Status geral do cluster
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -A --show-labels

# Recursos por namespace
kubectl get all -n app
kubectl get all -n observability
kubectl get all -n kube-system

# Uso de recursos
kubectl top nodes
kubectl top pods -A

# Events do cluster (últimos problemas)
kubectl get events --sort-by=.metadata.creationTimestamp -A

# Verificar conectividade entre pods
kubectl exec -it <pod-name> -n app -- curl localhost:8000
kubectl exec -it <pod-name> -n app -- nslookup prometheus-stack-kube-prom-prometheus.observability.svc.cluster.local

# Logs em tempo real
kubectl logs -f deployment/python-app -n app
kubectl logs -f prometheus-prometheus-stack-kube-prom-prometheus-0 -n observability
```

### Script de Diagnóstico Rápido

Criar arquivo `diagnostic.sh`:
```bash
#!/bin/bash
echo "=== EKS Cluster Diagnostic ==="
echo ""

echo "1. Cluster Info:"
kubectl cluster-info

echo -e "\n2. Nodes Status:"
kubectl get nodes -o wide

echo -e "\n3. All Pods Status:"
kubectl get pods -A

echo -e "\n4. Services:"
kubectl get svc -A

echo -e "\n5. Recent Events:"
kubectl get events --sort-by=.metadata.creationTimestamp -A | tail -10

echo -e "\n6. Resource Usage:"
kubectl top nodes 2>/dev/null || echo "Metrics server not available"
```

Executar:
```bash
chmod +x diagnostic.sh
./diagnostic.sh
```

## Limpeza de Recursos

### Limpeza Rápida
```bash
# Script automatizado
./deploy.sh cleanup

# Confirmar quando solicitado
```

### Limpeza Manual Detalhada
```bash
# Passo 1: Remover aplicação
kubectl delete namespace app

# Passo 2: Remover observabilidade  
kubectl delete namespace observability

# Passo 3: Aguardar Load Balancers serem removidos (importante!)
echo "Aguardando remoção dos Load Balancers..."
sleep 60

# Passo 4: Destruir infraestrutura
cd iac_eks
terraform destroy -auto-approve

# Passo 5: Limpar ECR (opcional)
aws ecr delete-repository --repository-name dvps --force --region us-east-1
```

**IMPORTANTE**: Sempre aguarde os Load Balancers serem removidos antes de executar `terraform destroy`, caso contrário pode haver recursos órfãos.

## Custos Estimados

### Recursos AWS (us-east-1)

| Recurso | Tipo | Quantidade | Custo/mês |
|---------|------|------------|-----------|
| EKS Control Plane | Managed | 1 | $73 |
| EC2 Instances | t3.medium | 3 | $95 |
| Application LB | ALB | 2 | $25 |
| NAT Gateway | Standard | 2 | $32 |
| EBS Volumes | gp3 | 150GB | $10 |
| **Total** | | | **~$235** |

### Otimização de Custos
- **Desenvolvimento**: Usar instâncias Spot (-70%)
- **Não-produção**: Schedule start/stop (-60%)
- **Right-sizing**: Ajustar instâncias baseado em métricas (-20%)

### Monitorar Custos
```bash
# Ver custos atuais (últimos 30 dias)
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=SERVICE
```

## Estrutura do Projeto

```
appeks/
├── .github/workflows/          # CI/CD pipelines
│   ├── ci-cd.yml              # Pipeline principal
│   └── infrastructure.yml     # Deploy de infraestrutura
├── codigo_fonte/              # Código Python
│   └── api.py                # API Flask principal
├── iac_eks/                   # Terraform modules
│   ├── modules/
│   │   ├── cluster/           # EKS cluster
│   │   ├── network/           # VPC, subnets
│   │   ├── prometheus/        # Observability stack
│   │   ├── managed-node-group/
│   │   └── aws-load-balancer-controller/
│   ├── modules.tf             # Definição dos módulos
│   ├── provider.tf            # Providers
│   ├── variables.tf           # Variáveis
│   └── terraform.tfvars       # Valores das variáveis
├── infra_artefatos/           # Kubernetes manifests
│   └── app/
│       ├── app.yaml          # Deployment e Service
│       └── servicemonitor.yaml
├── tests/                     # Testes automatizados
│   └── test_api.py           # Testes da API
├── grafana/                   # Dashboards customizados
│   └── python-app-dashboard.json
├── deploy.sh                  # Script de deploy (Linux/Mac)
├── deploy.ps1                 # Script de deploy (Windows)
├── Dockerfile                 # Container da aplicação
├── requirements.txt           # Dependências Python
├── architecture-diagram.drawio # Diagrama da arquitetura
├── ARCHITECTURE.md            # Documentação da arquitetura
└── README.md                 # Este arquivo
```

## Contribuição

### Como Contribuir

1. **Fork** o repositório
2. **Crie** uma branch: `git checkout -b feature/nova-feature`
3. **Commit** suas mudanças: `git commit -m 'Add nova feature'`
4. **Push** para a branch: `git push origin feature/nova-feature`
5. **Abra** um Pull Request

### Padrões do Projeto

- **Commits**: Use [Conventional Commits](https://www.conventionalcommits.org/)
- **Terraform**: Siga o [Terraform Style Guide](https://www.terraform.io/docs/language/style.html)
- **Python**: Siga [PEP 8](https://www.python.org/dev/peps/pep-0008/)
- **Kubernetes**: Use [YAML best practices](https://kubernetes.io/docs/concepts/configuration/overview/)

## Licença

Este projeto está sob a [Licença MIT](LICENSE). Veja o arquivo LICENSE para mais detalhes.

## Recursos Adicionais

- [Documentação da Arquitetura](ARCHITECTURE.md)
- [Guia de Deploy](DEPLOY_GUIDE.md)  
- [Dashboard do Grafana](grafana/python-app-dashboard.json)
- [Diagrama da Arquitetura](architecture-diagram.drawio)

## Suporte

Para dúvidas e problemas:
1. Consulte a seção [Troubleshooting](#troubleshooting)
2. Verifique as [Issues existentes](https://github.com/peddepri/appeks/issues)
3. Abra uma nova Issue se necessário

---

**Desenvolvido com foco em produção, observabilidade e melhores práticas de DevOps.**