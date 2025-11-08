# Arquitetura do Projeto - EKS com Observabilidade

## Visão Geral da Arquitetura

Este projeto implementa uma arquitetura completa de cluster EKS na AWS com observabilidade avançada. O diagrama `architecture-diagram.drawio` fornece uma representação visual detalhada que pode ser aberta no draw.io.

## Componentes da Arquitetura

### 1. **Camada de Rede (VPC)**
- **VPC**: 10.0.0.0/16
- **Subnets Públicas**: 
  - us-east-1a: 10.0.1.0/24
  - us-east-1b: 10.0.2.0/24
- **Subnets Privadas**:
  - us-east-1a: 10.0.3.0/24
  - us-east-1b: 10.0.4.0/24
- **Internet Gateway**: Para acesso à internet
- **NAT Gateways**: Um por AZ para saída das subnets privadas

### 2. **Cluster EKS**
- **Control Plane**: Gerenciado pela AWS
- **Worker Nodes**: t3.medium distribuídos nas AZs
- **Managed Node Groups**: Auto-scaling configurado
- **RBAC**: Controle de acesso baseado em roles

### 3. **Load Balancing**
- **AWS Load Balancer Controller**: Gerencia ALBs automaticamente
- **Application Load Balancer**: Exposição dos serviços
- **Service Discovery**: Integração com Kubernetes services

### 4. **Container Registry**
- **Amazon ECR**: Armazenamento das imagens Docker
- **Integração CI/CD**: Push automático via GitHub Actions
- **Versionamento**: Tags baseadas em commits

### 5. **Aplicação Python**
- **Flask API**: Endpoints REST para comentários
- **Métricas Prometheus**: Instrumentação customizada
- **Health Checks**: Probes de liveness e readiness
- **Multi-Port**: 8000 (API) e 7000 (métricas)

### 6. **Stack de Observabilidade**

#### **Prometheus**
- **Service Discovery**: Detecção automática de targets
- **Scraping**: Coleta de métricas da aplicação e cluster
- **Retention**: Armazenamento de dados históricos
- **AlertManager Integration**: Envio de alertas

#### **Grafana**
- **Dashboards**: Visualizações pré-configuradas
- **Data Source**: Prometheus como fonte de dados
- **Alerting**: Notificações baseadas em métricas
- **User Management**: Controle de acesso

#### **AlertManager**
- **Route Configuration**: Roteamento de alertas
- **Notification Channels**: Email, Slack, webhook
- **Grouping**: Agrupamento de alertas similares
- **Silencing**: Controle de ruído

### 7. **CI/CD Pipeline**
- **GitHub Actions**: Automação de build e deploy
- **Multi-Stage**: Build, test, push, deploy
- **Security Scanning**: Verificação de vulnerabilidades
- **Rollout Verification**: Validação de deploy

## Fluxo de Dados

### **1. Desenvolvimento → Deploy**
```
Desenvolvedor → GitHub → GitHub Actions → ECR → EKS
```

### **2. Requisições de Usuário**
```
Usuário → ALB → Service → Pod (Python API)
```

### **3. Coleta de Métricas**
```
Python App → Prometheus → Grafana → Dashboard
```

### **4. Alertas**
```
Prometheus → AlertManager → Notificação
```

## Portas e Endpoints

### **Aplicação Python**
- **8000/tcp**: API REST (público via ALB)
- **7000/tcp**: Métricas Prometheus (interno)

### **Observabilidade**
- **9090/tcp**: Prometheus UI
- **3000/tcp**: Grafana Dashboard
- **9093/tcp**: AlertManager UI

### **Cluster Kubernetes**
- **443/tcp**: API Server (TLS)
- **10250/tcp**: Kubelet API
- **30000-32767/tcp**: NodePort range

## Security Groups

### **EKS Control Plane**
- Ingress: 443 from worker nodes
- Egress: All traffic

### **Worker Nodes**
- Ingress: 1025-65535 from control plane
- Ingress: 443 from control plane  
- Egress: All traffic

### **ALB Security Group**
- Ingress: 80, 443, 8000, 7000, 9090, 3000 from 0.0.0.0/0
- Egress: All to worker nodes

## Escalabilidade

### **Horizontal Pod Autoscaler (HPA)**
- Baseado em CPU/Memória
- Min: 2 replicas
- Max: 10 replicas

### **Cluster Autoscaler**
- Min nodes: 2
- Max nodes: 10
- Baseado em resource requests

### **Managed Node Groups**
- Auto Scaling Groups da AWS
- Multi-AZ distribution
- Automatic updates

## Monitoramento e Alertas

### **Métricas da Aplicação**
- `app_requests_total`: Total de requisições
- `app_request_duration_seconds`: Latência
- `app_comments_total`: Comentários por content_id
- `app_active_connections`: Conexões ativas

### **Métricas do Cluster**
- CPU/Memory utilization
- Pod/Node status  
- Network metrics
- Storage metrics

### **Alertas Configurados**
- **PythonAppHighErrorRate**: Taxa de erro > 5%
- **PythonAppHighLatency**: P95 > 1 segundo
- **PythonAppDown**: Aplicação indisponível
- **KubernetesNodeNotReady**: Node não pronto
- **KubernetesPodCrashLooping**: Pod reiniciando

## Backup e Recovery

### **Configurações**
- **Terraform State**: S3 backend com versionamento
- **Kubernetes Configs**: Git como fonte da verdade
- **Grafana Dashboards**: Exportados em JSON

### **Dados**
- **Prometheus**: Persistent Volume (EBS)
- **Grafana**: ConfigMaps para dashboards
- **Application**: Stateless (sem dados persistentes)

## Custos Estimados (us-east-1)

### **Componentes Principais**
- **EKS Control Plane**: $73/mês
- **EC2 Instances** (t3.medium x3): $95/mês
- **ALB**: $22/mês
- **NAT Gateway**: $32/mês
- **EBS Volumes**: $10/mês

**Total**: ~$232/mês

### **Otimizações**
- Usar Spot Instances para desenvolvimento
- Right-sizing baseado em métricas
- Schedule de parada para ambientes não-produção

## Disaster Recovery

### **RTO/RPO**
- **RTO**: 15-30 minutos (novo deploy)
- **RPO**: 15 segundos (métricas)

### **Backup Strategy**
- **Configs**: Git repositories
- **Infrastructure**: Terraform state
- **Metrics**: Prometheus retention

## Compliance e Security

### **Encryption**
- **At Rest**: EBS volumes encriptados
- **In Transit**: TLS para todas as comunicações
- **Secrets**: Kubernetes secrets + AWS IAM

### **Access Control**
- **RBAC**: Kubernetes role-based access
- **IAM**: AWS identity and access management
- **Network**: Security groups + NACLs

### **Auditing**
- **CloudTrail**: AWS API calls
- **EKS Audit**: Kubernetes audit logs
- **Application**: Structured logging

## Troubleshooting Guide

### **Comandos Úteis**
```bash
# Status do cluster
kubectl get nodes
kubectl get pods -A

# Logs da aplicação  
kubectl logs -f deployment/python-app -n app

# Métricas
kubectl top nodes
kubectl top pods -A

# Prometheus targets
curl http://<prometheus-url>:9090/api/v1/targets
```

### **Problemas Comuns**
1. **Pods não iniciam**: Verificar resources e images
2. **Métricas missing**: Verificar ServiceMonitor
3. **Alta latência**: Verificar resource limits
4. **ALB timeout**: Verificar health checks

---

**Para visualizar o diagrama completo, abra o arquivo `architecture-diagram.drawio` no draw.io**