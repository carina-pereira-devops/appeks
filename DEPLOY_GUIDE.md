# Guia de Deploy - EKS com Observabilidade

## Visão Geral do Projeto

Este projeto implementa uma solução completa de cluster Amazon EKS com observabilidade usando Terraform. Inclui:

- **Cluster EKS** com managed node groups
- **Stack de observabilidade** completa (Prometheus + Grafana + AlertManager)
- **Aplicação Python** com métricas customizadas
- **CI/CD automatizado** com GitHub Actions
- **Dashboards** pré-configurados no Grafana
- **Alertas** customizados para monitoramento

## Pré-requisitos

### Ferramentas necessárias:
- AWS CLI (configurado com credenciais válidas)
- Terraform >= 1.5.7
- kubectl
- Docker (para build local)
- Git

### Configuração inicial:
```bash
# Configurar AWS CLI
aws configure

# Verificar credenciais
aws sts get-caller-identity
```

## Deploy Rápido

### Opção 1: Script Automatizado

**Linux/Mac:**
```bash
chmod +x deploy.sh
./deploy.sh deploy-all
```

**Windows:**
```powershell
.\deploy.ps1 deploy-all
```

### Opção 2: Deploy Manual

1. **Infraestrutura:**
```bash
cd iac_eks
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

2. **Configurar kubectl:**
```bash
aws eks update-kubeconfig --name ekspp-cluster --region us-east-1
```

3. **Deploy da aplicação:**
```bash
# Build e push da imagem
docker build -t <account-id>.dkr.ecr.us-east-1.amazonaws.com/dvps:latest .
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/dvps:latest

# Deploy no Kubernetes
kubectl apply -f infra_artefatos/app/
```

## Configuração do CI/CD

### GitHub Secrets necessários:
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`

### Pipelines disponíveis:
- **CI/CD Principal**: Executa em push para main
- **Deploy de Infraestrutura**: Workflow manual

## Testando a Aplicação

### Obter endpoints:
```bash
kubectl get svc -n app python-service
kubectl get svc -n observability
```

### Testar API:
```bash
# Health check
curl http://<load-balancer>:8000/

# Criar comentário
curl -X POST http://<load-balancer>:8000/api/comment/new \
  -H 'Content-Type: application/json' \
  -d '{"email":"test@example.com","comment":"Hello World!","content_id":1}'

# Listar comentários
curl http://<load-balancer>:8000/api/comment/list/1

# Verificar métricas
curl http://<load-balancer>:7000/metrics
```

## Acessando o Monitoramento

### Prometheus:
- URL: `http://<prometheus-lb>:9090`
- Targets: Verificar em Status > Targets

### Grafana:
- URL: `http://<grafana-lb>:3000`
- Login: admin / admin123
- Dashboards pré-configurados disponíveis

### AlertManager:
- URL: `http://<alertmanager-lb>:9093`
- Regras de alerta configuradas para:
  - Alta taxa de erro (>5%)
  - Alta latência (>1s)
  - Aplicação indisponível
  - Pods reiniciando

## Estrutura do Projeto

```
appeks/
├── iac_eks/                    # Infraestrutura Terraform
│   ├── modules/
│   │   ├── cluster/           # Configuração EKS
│   │   ├── network/           # VPC e subnets
│   │   ├── prometheus/        # Stack observabilidade
│   │   └── aws-load-balancer-controller/
│   ├── modules.tf
│   ├── provider.tf
│   └── terraform.tfvars
├── codigo_fonte/              # Aplicação Python
│   └── api.py
├── infra_artefatos/          # Manifests Kubernetes
│   ├── app/                  # Aplicação
│   └── argo/                 # ArgoCD
├── .github/workflows/        # Pipelines CI/CD
├── tests/                    # Testes automatizados
├── grafana/                  # Dashboards customizados
├── deploy.sh / deploy.ps1    # Scripts de automação
└── README.md
```

## Métricas Disponíveis

A aplicação expõe as seguintes métricas:

- `app_requests_total` - Total de requisições
- `app_request_duration_seconds` - Duração das requisições
- `app_comments_total` - Total de comentários por content_id
- `app_active_connections` - Conexões ativas

## Monitoramento e Alertas

### Dashboards do Grafana:
1. **Python Application Metrics** - Métricas da aplicação
2. **Kubernetes Cluster** - Métricas do cluster
3. **Node Exporter** - Métricas dos nodes

### Alertas configurados:
- **PythonAppHighErrorRate** - Taxa de erro >5%
- **PythonAppHighLatency** - Latência P95 >1s
- **PythonAppDown** - Aplicação indisponível
- **KubernetesNodeNotReady** - Node não pronto
- **KubernetesPodCrashLooping** - Pod reiniciando

## Troubleshooting

### Problemas comuns:

1. **Pods não iniciam:**
```bash
kubectl describe pods -n app
kubectl logs -n app <pod-name>
```

2. **Métricas não aparecem:**
```bash
kubectl get servicemonitor -n app
# Verificar targets no Prometheus
```

3. **Load Balancer não responde:**
```bash
# Verificar security groups
# Aguardar provisionamento (pode demorar 5-10 min)
```

### Logs importantes:
```bash
# Aplicação
kubectl logs -f -n app deployment/python-app

# Prometheus
kubectl logs -f -n observability prometheus-prometheus-stack-kube-prom-prometheus-0

# Grafana
kubectl logs -f -n observability deployment/prometheus-stack-grafana
```

## Custos Estimados

**Recursos principais (us-east-1):**
- EKS Control Plane: ~$73/mês
- EC2 Instances (t3.medium x3): ~$95/mês
- Load Balancers: ~$25/mês
- EBS Volumes: ~$10/mês

**Total estimado: ~$203/mês**

### Otimização de custos:
- Usar instâncias Spot para desenvolvimento
- Configurar auto-scaling
- Ajustar tamanhos de instância conforme necessário

## Limpeza de Recursos

### Remover aplicação:
```bash
kubectl delete -f infra_artefatos/app/
```

### Destruir infraestrutura:
```bash
cd iac_eks
terraform destroy -auto-approve
```

### Script automatizado:
```bash
./deploy.sh cleanup  # Linux/Mac
.\deploy.ps1 cleanup  # Windows
```

## Próximos Passos

1. **Configurar alertas por email/Slack**
2. **Implementar GitOps com ArgoCD**
3. **Adicionar mais métricas customizadas**
4. **Configurar backup de dados**
5. **Implementar blue/green deployment**

## Suporte

- **Repositório**: https://github.com/peddepri/appeks
- **Documentação**: README.md
- **Issues**: Use o GitHub Issues para reportar problemas

---

**Projeto criado com foco em produção, observabilidade e automação completa.**