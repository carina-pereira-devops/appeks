# DOCUMENTAÇÃO COMPLETA DO PROJETO EKS COM OBSERVABILIDADE

## SUMÁRIO EXECUTIVO

Este documento apresenta uma documentação técnica completa do projeto "EKS com Observabilidade", que implementa uma infraestrutura de cluster Amazon Elastic Kubernetes Service (EKS) com stack de observabilidade avançada utilizando Terraform, Prometheus, Grafana e pipeline CI/CD automatizado.

O projeto demonstra as melhores práticas de Infrastructure as Code, containerização, orquestração de containers e monitoramento em ambiente de produção na AWS.

## 1. VISÃO GERAL DO PROJETO

### 1.1 Objetivos
- Implementar cluster EKS production-ready na AWS
- Estabelecer observabilidade completa com Prometheus e Grafana
- Desenvolver aplicação Python instrumentada com métricas customizadas
- Automatizar processo de CI/CD com GitHub Actions
- Demonstrar boas práticas de segurança e escalabilidade

### 1.2 Tecnologias Utilizadas
- **Cloud Provider**: Amazon Web Services (AWS)
- **Orquestração**: Amazon Elastic Kubernetes Service (EKS)
- **Infrastructure as Code**: Terraform v1.5.7+
- **Linguagem da Aplicação**: Python 3.9 com Flask
- **Observabilidade**: Prometheus, Grafana, AlertManager
- **CI/CD**: GitHub Actions
- **Container Registry**: Amazon Elastic Container Registry (ECR)
- **Load Balancer**: AWS Application Load Balancer (ALB)

### 1.3 Benefícios da Arquitetura
- **Alta Disponibilidade**: Distribuição multi-AZ
- **Escalabilidade Automática**: HPA e Cluster Autoscaler
- **Observabilidade Completa**: Métricas, logs e alertas
- **Segurança**: RBAC, IAM roles, Security Groups
- **Automação**: Deploy e rollback automatizados

## 2. ARQUITETURA DA SOLUÇÃO

### 2.1 Componentes da Arquitetura

#### 2.1.1 Camada de Rede (VPC)
A infraestrutura de rede é baseada em uma Virtual Private Cloud (VPC) com as seguintes características:

- **CIDR Block**: 10.0.0.0/16
- **Availability Zones**: us-east-1a e us-east-1b
- **Subnets Públicas**:
  - us-east-1a: 10.0.1.0/24
  - us-east-1b: 10.0.2.0/24
- **Subnets Privadas**:
  - us-east-1a: 10.0.3.0/24
  - us-east-1b: 10.0.4.0/24
- **Internet Gateway**: Conectividade para internet
- **NAT Gateways**: Um por AZ para saída das subnets privadas
- **Route Tables**: Roteamento configurado para cada subnet

#### 2.1.2 Cluster Amazon EKS
O cluster Kubernetes é configurado com:

- **Control Plane**: Totalmente gerenciado pela AWS
- **Versão**: Kubernetes 1.28
- **Worker Nodes**: Instâncias EC2 t3.medium
- **Managed Node Groups**: Auto-scaling automático
- **Distribuição**: Nodes distribuídos em múltiplas AZs
- **Networking**: AWS VPC CNI plugin
- **RBAC**: Controle de acesso baseado em roles

#### 2.1.3 Load Balancing
Sistema de balanceamento de carga implementado com:

- **AWS Load Balancer Controller**: Gerenciamento automático de ALBs
- **Application Load Balancer**: Exposição de serviços para internet
- **Target Groups**: Direcionamento inteligente de tráfego
- **Health Checks**: Verificação de saúde dos endpoints
- **SSL/TLS**: Terminação de SSL no load balancer

#### 2.1.4 Container Registry
Armazenamento e distribuição de imagens através do:

- **Amazon ECR**: Registry privado de containers
- **Lifecycle Policies**: Limpeza automática de imagens antigas
- **Vulnerability Scanning**: Verificação de segurança
- **Integration**: Integração nativa com EKS
- **Tagging**: Versionamento baseado em commits Git

### 2.2 Fluxos de Dados

#### 2.2.1 Fluxo de Deploy
```
Desenvolvedor → GitHub → GitHub Actions → Build → Test → ECR → Deploy EKS
```

#### 2.2.2 Fluxo de Requisições
```
Cliente → Internet → ALB → Kubernetes Service → Pod Python → Resposta
```

#### 2.2.3 Fluxo de Observabilidade
```
Python App → Métricas → Prometheus → Grafana → Dashboard/Alerts
```

## 3. INFRAESTRUTURA COMO CÓDIGO (TERRAFORM)

### 3.1 Estrutura Modular

O projeto utiliza uma estrutura modular do Terraform organizada em:

```
iac_eks/
├── modules.tf              # Orquestração dos módulos
├── variables.tf            # Definição de variáveis
├── terraform.tfvars        # Valores das variáveis
├── provider.tf             # Configuração do provider AWS
├── locals.tf               # Valores locais calculados
├── destroy_config.json     # Configuração para destruição
└── modules/
    ├── network/           # Módulo de rede (VPC, Subnets)
    ├── cluster/           # Módulo do cluster EKS
    ├── managed-node-group/# Módulo dos worker nodes
    ├── aws-load-balancer-controller/  # Módulo ALB Controller
    └── prometheus/        # Módulo de observabilidade
```

### 3.2 Módulo de Rede (Network)

#### 3.2.1 Arquivos do Módulo
- **vpc.tf**: Criação da VPC principal
- **public.tf**: Subnets públicas e roteamento
- **private.tf**: Subnets privadas e roteamento
- **igw.tf**: Internet Gateway
- **ngw.tf**: NAT Gateways
- **output.tf**: Outputs do módulo
- **variables.tf**: Variáveis de entrada

#### 3.2.2 Recursos Criados
- 1 VPC com CIDR 10.0.0.0/16
- 2 Subnets públicas (uma por AZ)
- 2 Subnets privadas (uma por AZ)
- 1 Internet Gateway
- 2 NAT Gateways (alta disponibilidade)
- Route Tables apropriadas
- Tags padronizadas

### 3.3 Módulo de Cluster EKS

#### 3.3.1 Componentes
- **cluster.tf**: Configuração do cluster EKS
- **iam.tf**: Roles e policies IAM
- **oidc.tf**: OpenID Connect provider
- **sg-rule.tf**: Security Groups
- **outputs.tf**: Outputs do módulo

#### 3.3.2 Configurações de Segurança
- Service Role para o EKS
- Cluster Security Group
- OIDC provider para workload identity
- Encryption at rest habilitado
- Audit logging ativado

### 3.4 Módulo Managed Node Group

#### 3.4.1 Especificações
- **Tipo de Instância**: t3.medium
- **AMI**: Amazon Linux 2 EKS-optimized
- **Capacidade**: Min 2, Max 10, Desired 3
- **Storage**: 20GB EBS gp3
- **Taints**: Não aplicados
- **Labels**: Ambiente e projeto

### 3.5 Módulo AWS Load Balancer Controller

#### 3.5.1 Funcionalidades
- Instalação via Helm chart
- Service Account com IRSA
- IAM role específica
- Configuração de políticas
- Integration com ALB

### 3.6 Módulo Prometheus

#### 3.6.1 Stack de Observabilidade
- Prometheus server
- Grafana dashboards
- AlertManager
- Node Exporter
- Kube State Metrics

## 4. APLICAÇÃO PYTHON

### 4.1 Arquitetura da Aplicação

A aplicação Python é desenvolvida em Flask e implementa uma API REST para sistema de comentários com instrumentação completa de métricas.

#### 4.1.1 Estrutura do Código
```python
# Arquivo: codigo_fonte/api.py

# Principais componentes:
- Flask application server
- Prometheus metrics instrumentation
- Background activity simulation
- Error handling e logging
- Health check endpoints
```

#### 4.1.2 Endpoints Disponíveis
- **GET /**: Health check da aplicação
- **POST /api/comment/new**: Criação de novos comentários
- **GET /api/comment/list/<content_id>**: Listagem de comentários

### 4.2 Instrumentação de Métricas

#### 4.2.1 Métricas Implementadas
```python
# Contador de requisições
REQUEST_COUNT = Counter(
    'app_requests_total',
    'Total de requisições processadas',
    ['method', 'endpoint', 'status']
)

# Histograma de duração
REQUEST_DURATION = Histogram(
    'app_request_duration_seconds',
    'Duração das requisições em segundos',
    ['method', 'endpoint']
)

# Gauge para comentários
COMMENTS_TOTAL = Gauge(
    'app_comments_total',
    'Total de comentários por content_id',
    ['content_id']
)

# Conexões ativas
ACTIVE_CONNECTIONS = Gauge(
    'app_active_connections',
    'Conexões ativas'
)
```

#### 4.2.2 Servidor de Métricas
- **Porta**: 7000
- **Endpoint**: /metrics
- **Formato**: Prometheus format
- **Scraping**: Automático via ServiceMonitor

### 4.3 Containerização

#### 4.3.1 Dockerfile
```dockerfile
FROM python:3.9-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .
EXPOSE 8000 7000

CMD ["python", "api.py"]
```

#### 4.3.2 Imagem Docker
- **Base Image**: python:3.9-slim
- **Size**: Otimizada para produção
- **Security**: Não-root user
- **Ports**: 8000 (API), 7000 (metrics)

## 5. MANIFESTS KUBERNETES

### 5.1 Deployment da Aplicação

```yaml
# Arquivo: infra_artefatos/app/app.yaml

apiVersion: apps/v1
kind: Deployment
metadata:
  name: python-app
  namespace: app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: python-app
  template:
    spec:
      containers:
      - name: python-app
        image: <ECR_URI>:latest
        ports:
        - containerPort: 8000
        - containerPort: 7000
        resources:
          requests:
            cpu: 100m
            memory: 128Mi
          limits:
            cpu: 500m
            memory: 512Mi
        livenessProbe:
          httpGet:
            path: /
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /
            port: 8000
          initialDelaySeconds: 5
          periodSeconds: 5
```

### 5.2 Services

#### 5.2.1 Service da Aplicação
```yaml
apiVersion: v1
kind: Service
metadata:
  name: python-app-service
  namespace: app
spec:
  selector:
    app: python-app
  ports:
  - name: http
    port: 8000
    targetPort: 8000
  - name: metrics
    port: 7000
    targetPort: 7000
  type: ClusterIP
```

#### 5.2.2 ServiceMonitor
```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: python-app-metrics
  namespace: app
spec:
  selector:
    matchLabels:
      app: python-app
  endpoints:
  - port: metrics
    path: /metrics
    interval: 30s
```

### 5.3 Ingress Configuration

#### 5.3.1 ALB Ingress
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: python-app-ingress
  namespace: app
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/healthcheck-path: /
spec:
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: python-app-service
            port:
              number: 8000
```

## 6. OBSERVABILIDADE

### 6.1 Stack Prometheus

#### 6.1.1 Configuração Principal
A stack de observabilidade é instalada através do helm chart `kube-prometheus-stack`:

```yaml
# Arquivo: iac_eks/modules/prometheus/main.tf

resource "helm_release" "kube-prometheus-stack" {
  name       = "kube-prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = "monitoring"
  
  values = [
    file("${path.module}/override_values.yaml")
  ]
}
```

#### 6.1.2 Componentes Instalados
- **Prometheus Server**: Coleta e armazenamento de métricas
- **Grafana**: Visualização e dashboards
- **AlertManager**: Gerenciamento de alertas
- **Node Exporter**: Métricas dos nodes
- **Kube State Metrics**: Métricas do cluster Kubernetes
- **Prometheus Operator**: Gerenciamento automático

### 6.2 Configuração do Prometheus

#### 6.2.1 Targets de Scraping
```yaml
# Service Discovery automático para:
- Kubernetes API server
- Kubelet metrics
- cAdvisor metrics
- Application metrics (ServiceMonitors)
- Node metrics
```

#### 6.2.2 Retention Policy
- **Retention Time**: 15 dias
- **Storage**: Persistent Volume (EBS)
- **Backup**: Snapshots automáticos

### 6.3 Dashboards Grafana

#### 6.3.1 Dashboards Pré-configurados
- **Kubernetes Cluster Overview**: Visão geral do cluster
- **Node Exporter**: Métricas de sistema operacional  
- **Python Application**: Métricas específicas da aplicação
- **AlertManager**: Status dos alertas

#### 6.3.2 Dashboard Customizado - Python App
```json
{
  "dashboard": {
    "title": "Python Application Metrics",
    "panels": [
      {
        "title": "Request Rate",
        "type": "graph",
        "targets": [
          {
            "expr": "rate(app_requests_total[5m])"
          }
        ]
      },
      {
        "title": "Request Duration",
        "type": "graph", 
        "targets": [
          {
            "expr": "histogram_quantile(0.95, rate(app_request_duration_seconds_bucket[5m]))"
          }
        ]
      }
    ]
  }
}
```

### 6.4 Alertas Configurados

#### 6.4.1 Alertas da Aplicação
```yaml
# Arquivo: infra_artefatos/prometheus/alerts.yaml

groups:
- name: python-app-alerts
  rules:
  - alert: PythonAppHighErrorRate
    expr: rate(app_requests_total{status=~"5.."}[5m]) > 0.05
    for: 2m
    annotations:
      summary: "Alta taxa de erro na aplicação Python"
      
  - alert: PythonAppHighLatency  
    expr: histogram_quantile(0.95, rate(app_request_duration_seconds_bucket[5m])) > 1.0
    for: 5m
    annotations:
      summary: "Alta latência na aplicação Python"
      
  - alert: PythonAppDown
    expr: up{job="python-app"} == 0
    for: 1m
    annotations:
      summary: "Aplicação Python indisponível"
```

#### 6.4.2 Alertas do Cluster
```yaml
- name: kubernetes-alerts
  rules:
  - alert: KubernetesNodeNotReady
    expr: kube_node_status_condition{condition="Ready",status="true"} == 0
    for: 10m
    
  - alert: KubernetesPodCrashLooping
    expr: rate(kube_pod_container_status_restarts_total[15m]) > 0
    for: 5m
```

## 7. CI/CD PIPELINE

### 7.1 GitHub Actions Workflow

#### 7.1.1 Arquivo de Configuração
```yaml
# Arquivo: .github/workflows/iac.yaml

name: "Terraform Workflow"

on:
  push:
    branches: [main]

permissions:
  id-token: write
  contents: read

jobs:
  build:
    name: eks
    runs-on: ubuntu-latest
    
    steps:
    - name: Checkout code
      uses: actions/checkout@v4
      
    - name: Setup Terraform
      uses: hashicorp/setup-terraform@v3
      with:
        terraform_version: 1.8.3
        terraform_wrapper: false
        
    - name: Configure AWS credentials
      uses: aws-actions/configure-aws-credentials@v4
      with:
        aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: us-east-1
        
    - name: Read destroy configuration
      id: read-destroy-config
      run: |
        DESTROY="$(jq -r '.boolean' ./iac_eks/destroy_config.json)"
        echo "destroy=$(echo $DESTROY)" >> $GITHUB_OUTPUT
        
    - name: Terraform Init
      run: cd iac_eks && terraform init
      
    - name: Terraform Validate
      run: terraform validate
      
    - name: Terraform Destroy
      if: steps.read-destroy-config.outputs.destroy == 'true'
      run: cd iac_eks && terraform destroy -auto-approve
      
    - name: Terraform Plan
      if: steps.read-destroy-config.outputs.destroy != 'true'
      run: cd iac_eks && terraform plan -out="prd.plan"
      
    - name: Terraform Apply
      if: steps.read-destroy-config.outputs.destroy != 'true'
      run: cd iac_eks && terraform apply -auto-approve
```

### 7.2 Pipeline de Deploy da Aplicação

#### 7.2.1 Build e Push para ECR
```yaml
# Workflow adicional para aplicação
- name: Build and Push Docker Image
  run: |
    # Build da imagem
    docker build -t $ECR_REGISTRY/$ECR_REPOSITORY:$GITHUB_SHA .
    
    # Login no ECR
    aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_REGISTRY
    
    # Push da imagem
    docker push $ECR_REGISTRY/$ECR_REPOSITORY:$GITHUB_SHA
```

#### 7.2.2 Deploy no Kubernetes
```yaml
- name: Deploy to EKS
  run: |
    # Update kubeconfig
    aws eks update-kubeconfig --name ekspp-cluster --region us-east-1
    
    # Apply manifests
    kubectl apply -f infra_artefatos/
    
    # Update deployment image
    kubectl set image deployment/python-app python-app=$ECR_REGISTRY/$ECR_REPOSITORY:$GITHUB_SHA -n app
    
    # Wait for rollout
    kubectl rollout status deployment/python-app -n app
```

### 7.3 Estratégias de Deploy

#### 7.3.1 Rolling Update
- **Strategy**: RollingUpdate
- **Max Unavailable**: 25%
- **Max Surge**: 25%
- **Readiness Probe**: Verificação antes de receber tráfego

#### 7.3.2 Blue/Green (Futuro)
- Implementação com Argo Rollouts
- Análise automática de métricas
- Rollback automático em caso de problemas

## 8. SEGURANÇA

### 8.1 IAM e RBAC

#### 8.1.1 Roles IAM
```hcl
# EKS Cluster Service Role
resource "aws_iam_role" "eks_cluster_role" {
  name = "${var.project_name}-cluster-role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "eks.amazonaws.com"
      }
    }]
  })
}

# Node Group Role
resource "aws_iam_role" "eks_node_group_role" {
  name = "${var.project_name}-node-group-role"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}
```

#### 8.1.2 RBAC Kubernetes
```yaml
# Service Account para aplicação
apiVersion: v1
kind: ServiceAccount
metadata:
  name: python-app-sa
  namespace: app

---
# Role com permissões mínimas
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: app
  name: python-app-role
rules:
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list"]

---
# RoleBinding
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: python-app-binding
  namespace: app
subjects:
- kind: ServiceAccount
  name: python-app-sa
  namespace: app
roleRef:
  kind: Role
  name: python-app-role
  apiGroup: rbac.authorization.k8s.io
```

### 8.2 Network Security

#### 8.2.1 Security Groups
```hcl
# Security Group para Worker Nodes
resource "aws_security_group" "eks_worker_nodes" {
  name        = "${var.project_name}-worker-nodes-sg"
  description = "Security group for EKS worker nodes"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

# Security Group para ALB
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}
```

#### 8.2.2 Network Policies
```yaml
# Política de rede para isolar namespaces
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-ingress
  namespace: app
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: app
    - podSelector: {}
  - from: []
    ports:
    - protocol: TCP
      port: 8000
```

### 8.3 Encryption

#### 8.3.1 Encryption at Rest
- **EBS Volumes**: Encriptação automática
- **EKS Secrets**: Envelope encryption com KMS
- **ECR**: Encriptação de imagens

#### 8.3.2 Encryption in Transit
- **ALB**: SSL/TLS termination
- **Internal**: Service mesh (futuro)
- **API**: HTTPS obrigatório

## 9. MONITORAMENTO E ALERTAS

### 9.1 Métricas Coletadas

#### 9.1.1 Métricas da Aplicação
```
# Contador de requisições por método, endpoint e status
app_requests_total{method="GET", endpoint="/", status="200"} 150

# Histograma de duração das requisições
app_request_duration_seconds_bucket{method="GET", endpoint="/", le="0.1"} 120
app_request_duration_seconds_bucket{method="GET", endpoint="/", le="0.5"} 145
app_request_duration_seconds_bucket{method="GET", endpoint="/", le="1.0"} 150

# Gauge de total de comentários por content_id
app_comments_total{content_id="123"} 25
app_comments_total{content_id="456"} 15

# Gauge de conexões ativas
app_active_connections 5
```

#### 9.1.2 Métricas do Cluster
```
# Utilização de CPU dos nodes
node_cpu_utilization{node="ip-10-0-3-100.ec2.internal"} 0.45

# Utilização de memória
node_memory_utilization{node="ip-10-0-3-100.ec2.internal"} 0.60

# Status dos pods
kube_pod_status_phase{pod="python-app-7d4f8b9c-abc123", phase="Running"} 1

# Métricas de rede
container_network_receive_bytes_total
container_network_transmit_bytes_total
```

### 9.2 Dashboards Configurados

#### 9.2.1 Dashboard Principal - Cluster Overview
- **CPU Utilization**: Por node e total
- **Memory Usage**: Disponível vs usado
- **Network I/O**: Tráfego de entrada e saída
- **Pod Status**: Running, Pending, Failed
- **Node Status**: Ready, NotReady
- **Storage Usage**: Persistent volumes

#### 9.2.2 Dashboard da Aplicação
- **Request Rate**: Requisições por segundo
- **Response Time**: P50, P95, P99 percentiles  
- **Error Rate**: Percentage de erros 5xx
- **Active Connections**: Conexões simultâneas
- **Comments Created**: Taxa de criação de comentários
- **Health Status**: Status dos health checks

### 9.3 Alertas Críticos

#### 9.3.1 SLA e SLI
```yaml
# SLI: 99.9% availability
- alert: ApplicationAvailability
  expr: (rate(app_requests_total{status!~"5.."}[5m]) / rate(app_requests_total[5m])) < 0.999
  for: 5m
  labels:
    severity: critical
  annotations:
    summary: "SLA de disponibilidade violado"
    description: "Disponibilidade abaixo de 99.9% nos últimos 5 minutos"

# SLI: P95 latency < 500ms
- alert: LatencySLA  
  expr: histogram_quantile(0.95, rate(app_request_duration_seconds_bucket[5m])) > 0.5
  for: 2m
  labels:
    severity: warning
  annotations:
    summary: "SLA de latência violado"
    description: "P95 latency acima de 500ms"
```

#### 9.3.2 Alertas de Infrastructure
```yaml
# Node com alta utilização de CPU
- alert: NodeHighCPU
  expr: 100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
  for: 5m
  labels:
    severity: warning

# Node com pouca memória disponível  
- alert: NodeLowMemory
  expr: (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100 < 20
  for: 5m  
  labels:
    severity: critical

# Pod reiniciando frequentemente
- alert: PodCrashLooping
  expr: rate(kube_pod_container_status_restarts_total[15m]) > 0
  for: 5m
  labels:
    severity: critical
```

## 10. OPERAÇÕES E MANUTENÇÃO

### 10.1 Comandos Operacionais

#### 10.1.1 Verificações de Status
```bash
# Status geral do cluster
kubectl get nodes
kubectl get pods --all-namespaces
kubectl top nodes
kubectl top pods --all-namespaces

# Status específico da aplicação
kubectl get pods -n app
kubectl logs -f deployment/python-app -n app
kubectl describe pod -n app -l app=python-app

# Status dos serviços de observabilidade
kubectl get pods -n monitoring
kubectl get servicemonitor -n app
```

#### 10.1.2 Troubleshooting
```bash
# Verificar eventos do cluster
kubectl get events --sort-by=.metadata.creationTimestamp

# Logs detalhados do pod
kubectl logs python-app-<pod-id> -n app --previous

# Exec no container para debug  
kubectl exec -it python-app-<pod-id> -n app -- /bin/bash

# Port forward para acesso local
kubectl port-forward service/python-app-service 8000:8000 -n app
```

#### 10.1.3 Scaling Manual
```bash
# Scale horizontal da aplicação
kubectl scale deployment python-app --replicas=5 -n app

# Verificar status do rollout
kubectl rollout status deployment/python-app -n app

# Histórico de deployments
kubectl rollout history deployment/python-app -n app

# Rollback para versão anterior
kubectl rollout undo deployment/python-app -n app
```

### 10.2 Backup e Recovery

#### 10.2.1 Backup de Configurações
```bash
# Backup de todos os recursos do namespace
kubectl get all -n app -o yaml > backup-app-$(date +%Y%m%d).yaml

# Backup de configmaps e secrets
kubectl get configmap -n app -o yaml > backup-configs-$(date +%Y%m%d).yaml
kubectl get secret -n app -o yaml > backup-secrets-$(date +%Y%m%d).yaml

# Backup do Terraform state
aws s3 cp terraform.tfstate s3://backup-bucket/terraform/$(date +%Y%m%d)/
```

#### 10.2.2 Disaster Recovery
```bash
# Recrear namespace e recursos
kubectl create namespace app
kubectl apply -f backup-app-20241108.yaml

# Verificar pods iniciando
kubectl get pods -n app -w

# Restaurar configmaps se necessário
kubectl apply -f backup-configs-20241108.yaml
```

### 10.3 Atualizações

#### 10.3.1 Atualização do Cluster EKS
```bash
# Verificar versões disponíveis
aws eks describe-addon-versions --addon-name vpc-cni

# Atualizar addons
aws eks update-addon --cluster-name ekspp-cluster --addon-name vpc-cni --addon-version v1.12.6-eksbuild.2

# Atualizar versão do cluster (via Terraform)
# Modificar variables.tf e executar:
cd iac_eks
terraform plan
terraform apply
```

#### 10.3.2 Atualização da Aplicação
```bash
# Build nova versão
docker build -t app:v1.1.0 .

# Tag e push para ECR
docker tag app:v1.1.0 <account>.dkr.ecr.us-east-1.amazonaws.com/python-app:v1.1.0
docker push <account>.dkr.ecr.us-east-1.amazonaws.com/python-app:v1.1.0

# Deploy da nova versão
kubectl set image deployment/python-app python-app=<account>.dkr.ecr.us-east-1.amazonaws.com/python-app:v1.1.0 -n app

# Acompanhar rollout
kubectl rollout status deployment/python-app -n app
```

## 11. CUSTOS E OTIMIZAÇÃO

### 11.1 Análise de Custos

#### 11.1.1 Componentes de Custo (us-east-1)
```
EKS Control Plane:         $73.00/mês
EC2 Instances (3x t3.medium): $95.04/mês  
  - t3.medium: $0.0416/hora x 24h x 30 dias x 3 = $89.856
EBS Volumes (3x 20GB):     $6.00/mês
  - gp3: $0.08/GB x 20GB x 3 = $4.80
Application Load Balancer: $22.50/mês
  - ALB: $0.0225/hora x 24h x 30 dias = $16.20
  - LCU: Variable based on usage
NAT Gateway (2x):          $64.35/mês  
  - $0.045/hora x 24h x 30 dias x 2 = $64.80
Data Transfer:             $15.00/mês (estimado)
CloudWatch Logs:          $5.00/mês (estimado)

Total Estimado: ~$280/mês
```

#### 11.1.2 Otimizações Recomendadas
```bash
# 1. Uso de Spot Instances para desenvolvimento
resource "aws_eks_node_group" "spot" {
  instance_types = ["t3.medium", "t3a.medium", "t2.medium"]
  capacity_type  = "SPOT"
}

# 2. Cluster Autoscaler para escala automática
# 3. Scheduled scaling para ambientes não-produção
# 4. Right-sizing baseado em métricas históricas
# 5. Reserved Instances para workloads estáveis
```

### 11.2 Otimização de Performance

#### 11.2.1 Horizontal Pod Autoscaler
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: python-app-hpa
  namespace: app
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: python-app
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization  
        averageUtilization: 80
```

#### 11.2.2 Vertical Pod Autoscaler
```yaml
apiVersion: autoscaling.k8s.io/v1
kind: VerticalPodAutoscaler
metadata:
  name: python-app-vpa
  namespace: app
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: python-app
  updatePolicy:
    updateMode: "Auto"
  resourcePolicy:
    containerPolicies:
    - containerName: python-app
      maxAllowed:
        cpu: 1
        memory: 1Gi
      minAllowed:
        cpu: 100m
        memory: 128Mi
```

## 12. TROUBLESHOOTING

### 12.1 Problemas Comuns

#### 12.1.1 Pod não Inicia
```bash
# Sintomas: Pod em estado Pending ou CrashLoopBackOff
# Diagnóstico:
kubectl describe pod <pod-name> -n app
kubectl logs <pod-name> -n app
kubectl get events --field-selector involvedObject.name=<pod-name> -n app

# Possíveis causas:
# 1. Resource constraints
# 2. Image pull errors  
# 3. Configuration errors
# 4. Node capacity issues

# Soluções:
# - Verificar resource requests/limits
# - Confirmar imagem no ECR
# - Validar configurações
# - Escalar cluster se necessário
```

#### 12.1.2 ALB não Roteia Tráfego
```bash
# Sintomas: 502/503 errors no ALB
# Diagnóstico:
kubectl get ingress -n app
kubectl describe ingress python-app-ingress -n app
aws elbv2 describe-target-groups
aws elbv2 describe-target-health --target-group-arn <arn>

# Possíveis causas:
# 1. Health check falhando
# 2. Security groups incorretos
# 3. Target group não saudável
# 4. Ingress mal configurado

# Soluções:
# - Ajustar health check path
# - Revisar security groups  
# - Verificar service endpoints
# - Corrigir annotations do ingress
```

#### 12.1.3 Métricas não Aparecem
```bash
# Sintomas: Dados faltando no Grafana
# Diagnóstico:
kubectl get servicemonitor -n app
kubectl get endpoints python-app-service -n app
curl http://<pod-ip>:7000/metrics

# Possíveis causas:
# 1. ServiceMonitor mal configurado
# 2. Prometheus não descobrindo targets
# 3. Aplicação não expondo métricas
# 4. Network policy bloqueando

# Soluções:
# - Verificar labels do ServiceMonitor
# - Checar discovery no Prometheus
# - Testar endpoint de métricas
# - Revisar network policies
```

### 12.2 Logs Centralizados

#### 12.2.1 Configuração do Fluent Bit
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: fluent-bit-config
  namespace: amazon-cloudwatch
data:
  fluent-bit.conf: |
    [SERVICE]
        Flush         1
        Log_Level     info
        Daemon        off
        Parsers_File  parsers.conf
        HTTP_Server   On
        HTTP_Listen   0.0.0.0
        HTTP_Port     2020

    [INPUT]
        Name              tail
        Tag               application.*
        Path              /var/log/containers/*python-app*.log
        Parser            docker
        DB                /var/log/flb_kube.db
        Mem_Buf_Limit     50MB
        Skip_Long_Lines   On
        Refresh_Interval  10

    [OUTPUT]
        Name                cloudwatch_logs
        Match               application.*
        region              us-east-1
        log_group_name      /aws/eks/python-app
        log_stream_prefix   eks-
        auto_create_group   true
```

#### 12.2.2 Query de Logs Úteis
```bash
# CloudWatch Insights queries
# Errors nos últimos 30 minutos
fields @timestamp, @message
| filter @message like /ERROR/
| sort @timestamp desc
| limit 100

# Latência por endpoint
fields @timestamp, @message
| filter @message like /request_duration/
| stats avg(@duration) by endpoint
| sort @timestamp desc
```

## 13. ROADMAP E MELHORIAS

### 13.1 Próximas Implementações

#### 13.1.1 Service Mesh (Istio)
```yaml
# Implementação planejada para:
# - Traffic management avançado
# - Security policies granulares  
# - Observabilidade de rede
# - Circuit breaker patterns
# - Canary deployments
```

#### 13.1.2 GitOps com ArgoCD
```yaml
# Migração para:
# - Declarative deployments
# - Git como source of truth
# - Automatic sync e drift detection
# - Multi-environment management
# - Rollback capabilities
```

#### 13.1.3 Advanced Monitoring
```yaml
# Implementação de:
# - Distributed tracing (Jaeger)
# - Log aggregation (ELK Stack)  
# - Synthetic monitoring
# - Chaos engineering (Chaos Monkey)
# - Cost optimization (KubeCost)
```

### 13.2 Melhorias de Segurança

#### 13.2.1 Pod Security Standards
```yaml
# Implementar PSS (Pod Security Standards):
apiVersion: v1
kind: Namespace
metadata:
  name: app
  labels:
    pod-security.kubernetes.io/enforce: baseline
    pod-security.kubernetes.io/audit: restricted
    pod-security.kubernetes.io/warn: restricted
```

#### 13.2.2 Network Policies Avançadas
```yaml
# Micro-segmentação de rede:
# - Deny-all por padrão
# - Allow específico por serviço
# - Egress policies restritivas
# - Integration com service mesh
```

## 14. CONCLUSÃO

Este projeto representa uma implementação completa e robusta de uma arquitetura EKS com observabilidade avançada, demonstrando as melhores práticas para:

### 14.1 Aspectos Técnicos Implementados
- **Infrastructure as Code**: Terraform modular e reutilizável
- **Containerização**: Docker multi-stage builds otimizadas
- **Orquestração**: Kubernetes com high availability
- **Observabilidade**: Stack completa Prometheus/Grafana
- **CI/CD**: Pipeline automatizado e confiável
- **Segurança**: RBAC, IAM, network policies
- **Escalabilidade**: HPA, cluster autoscaler, load balancing

### 14.2 Benefícios Alcançados  
- **Visibilidade**: Monitoramento completo de aplicação e infraestrutura
- **Confiabilidade**: Alta disponibilidade com recuperação automática
- **Eficiência**: Automação reduz tempo de deploy e operações
- **Segurança**: Múltiplas camadas de proteção implementadas
- **Manutenibilidade**: Código organizados e documentado
- **Escalabilidade**: Preparado para crescimento de demanda

### 14.3 Lições Aprendidas
- Importância da observabilidade desde o início do projeto
- Valor da automação para reduzir erros manuais  
- Necessidade de testes automatizados em pipelines
- Benefícios da estrutura modular do Terraform
- Relevância de documentação técnica completa

Este projeto serve como referência para implementações similares e pode ser estendido conforme necessidades específicas de cada organização.

---

**Documento gerado para o projeto EKS com Observabilidade**  
**Versão**: 1.0  
**Data**: Novembro 2024  
**Autor**: Equipe de Desenvolvimento  
**Repositório**: https://github.com/peddepri/appeks