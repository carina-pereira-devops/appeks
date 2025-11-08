#!/bin/bash

# Script de deploy para EKS com Observabilidade
# Autor: Carina Pereira DevOps

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variáveis
AWS_REGION=${AWS_REGION:-us-east-1}
CLUSTER_NAME=${CLUSTER_NAME:-ekspp-cluster}
ECR_REPOSITORY=${ECR_REPOSITORY:-dvps}

# Funções auxiliares
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Verificando pré-requisitos..."
    
    # Verificar AWS CLI
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI não encontrado. Instale: https://aws.amazon.com/cli/"
        exit 1
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform não encontrado. Instale: https://terraform.io/downloads.html"
        exit 1
    fi
    
    # Verificar kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl não encontrado. Instale: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    fi
    
    # Verificar Docker (opcional)
    if ! command -v docker &> /dev/null; then
        log_warning "Docker não encontrado. Necessário para build local da imagem."
    fi
    
    # Verificar credenciais AWS
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "Credenciais AWS não configuradas. Execute: aws configure"
        exit 1
    fi
    
    log_success "Pré-requisitos verificados com sucesso!"
}

deploy_infrastructure() {
    log_info "Iniciando deploy da infraestrutura..."
    
    cd iac_eks
    
    # Inicializar Terraform
    log_info "Inicializando Terraform..."
    terraform init
    
    # Validar configuração
    log_info "Validando configuração Terraform..."
    terraform validate
    
    # Planejar deploy
    log_info "Gerando plano Terraform..."
    terraform plan -out=tfplan
    
    # Confirmar deploy
    read -p "Deseja aplicar as mudanças? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Aplicando infraestrutura..."
        terraform apply tfplan
        log_success "Infraestrutura criada com sucesso!"
    else
        log_warning "Deploy cancelado pelo usuário."
        exit 0
    fi
    
    cd ..
}

configure_kubectl() {
    log_info "Configurando kubectl..."
    
    # Atualizar kubeconfig
    aws eks update-kubeconfig --name $CLUSTER_NAME --region $AWS_REGION
    
    # Verificar conectividade
    log_info "Verificando conectividade com o cluster..."
    kubectl get nodes
    
    log_success "kubectl configurado com sucesso!"
}

build_and_push_image() {
    log_info "Fazendo build e push da imagem Docker..."
    
    # Obter account ID
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    ECR_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
    
    # Login no ECR
    log_info "Fazendo login no ECR..."
    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_URI
    
    # Verificar se repositório existe, se não, criar
    if ! aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $AWS_REGION &> /dev/null; then
        log_info "Criando repositório ECR..."
        aws ecr create-repository --repository-name $ECR_REPOSITORY --region $AWS_REGION
    fi
    
    # Build da imagem
    log_info "Fazendo build da imagem..."
    docker build -t $ECR_URI/$ECR_REPOSITORY:latest .
    
    # Push da imagem
    log_info "Enviando imagem para ECR..."
    docker push $ECR_URI/$ECR_REPOSITORY:latest
    
    # Atualizar manifests com a nova imagem
    log_info "Atualizando manifests Kubernetes..."
    sed -i "s|535002861869.dkr.ecr.us-east-1.amazonaws.com/dvps:latest|$ECR_URI/$ECR_REPOSITORY:latest|g" infra_artefatos/app/app.yaml
    
    log_success "Imagem construída e enviada com sucesso!"
}

deploy_application() {
    log_info "Fazendo deploy da aplicação..."
    
    # Aplicar manifests
    log_info "Aplicando manifests Kubernetes..."
    kubectl apply -f infra_artefatos/app/app.yaml
    kubectl apply -f infra_artefatos/app/servicemonitor.yaml
    
    # Aguardar rollout
    log_info "Aguardando deploy da aplicação..."
    kubectl rollout status deployment/python-app -n app --timeout=300s
    
    # Verificar status
    log_info "Verificando status da aplicação..."
    kubectl get pods -n app
    kubectl get services -n app
    
    log_success "Aplicação deployada com sucesso!"
}

get_endpoints() {
    log_info "Obtendo endpoints dos serviços..."
    
    echo -e "\n${GREEN}=== ENDPOINTS DOS SERVIÇOS ===${NC}"
    
    # Aplicação
    APP_ENDPOINT=$(kubectl get svc -n app python-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Aguardando...")
    echo -e "${BLUE}Aplicação (API):${NC} http://$APP_ENDPOINT:8000"
    echo -e "${BLUE}Aplicação (Métricas):${NC} http://$APP_ENDPOINT:7000/metrics"
    
    # Prometheus
    PROMETHEUS_ENDPOINT=$(kubectl get svc -n observability prometheus-stack-kube-prom-prometheus -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Aguardando...")
    echo -e "${BLUE}Prometheus:${NC} http://$PROMETHEUS_ENDPOINT:9090"
    
    # Grafana
    GRAFANA_ENDPOINT=$(kubectl get svc -n observability prometheus-stack-grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Aguardando...")
    echo -e "${BLUE}Grafana:${NC} http://$GRAFANA_ENDPOINT:3000"
    echo -e "${BLUE}Grafana Login:${NC} admin / admin123"
    
    echo -e "\n${YELLOW}Nota: Os Load Balancers podem demorar alguns minutos para ficarem disponíveis.${NC}"
    
    # Salvar endpoints em arquivo
    cat > endpoints.txt << EOF
=== ENDPOINTS DOS SERVIÇOS ===

Aplicação (API): http://$APP_ENDPOINT:8000
Aplicação (Métricas): http://$APP_ENDPOINT:7000/metrics
Prometheus: http://$PROMETHEUS_ENDPOINT:9090  
Grafana: http://$GRAFANA_ENDPOINT:3000 (admin / admin123)

Comandos úteis:
- Health Check: curl http://$APP_ENDPOINT:8000/
- Métricas: curl http://$APP_ENDPOINT:7000/metrics
- Exemplo POST: curl -sv $APP_ENDPOINT:8000/api/comment/new -X POST -H 'Content-Type: application/json' -d '{"email":"test@example.com","comment":"Hello World!","content_id":1}'
EOF
    
    log_success "Endpoints salvos em endpoints.txt"
}

run_tests() {
    log_info "Executando testes..."
    
    # Aguardar aplicação ficar disponível
    log_info "Aguardando aplicação ficar disponível..."
    kubectl wait --for=condition=ready pod -l app=python-app -n app --timeout=300s
    
    # Port forward para testes locais
    log_info "Configurando port-forward para testes..."
    kubectl port-forward -n app svc/python-service 8080:8000 &
    PORT_FORWARD_PID=$!
    
    sleep 10
    
    # Executar testes básicos
    log_info "Executando testes básicos..."
    
    # Health check
    if curl -s http://localhost:8080/ | grep -q "healthy"; then
        log_success "Health check: OK"
    else
        log_error "Health check: FAIL"
    fi
    
    # Teste de criação de comentário
    if curl -s -X POST http://localhost:8080/api/comment/new \
        -H 'Content-Type: application/json' \
        -d '{"email":"test@example.com","comment":"Test comment","content_id":1}' | grep -q "SUCCESS"; then
        log_success "Criação de comentário: OK"
    else
        log_error "Criação de comentário: FAIL"
    fi
    
    # Teste de listagem
    if curl -s http://localhost:8080/api/comment/list/1 | grep -q "test@example.com"; then
        log_success "Listagem de comentários: OK"
    else
        log_error "Listagem de comentários: FAIL"
    fi
    
    # Parar port-forward
    kill $PORT_FORWARD_PID 2>/dev/null || true
    
    log_success "Testes concluídos!"
}

cleanup() {
    log_info "Iniciando limpeza de recursos..."
    
    read -p "Deseja remover TODA a infraestrutura? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Remover aplicação
        log_info "Removendo aplicação..."
        kubectl delete -f infra_artefatos/app/ 2>/dev/null || true
        
        # Remover infraestrutura
        log_info "Removendo infraestrutura..."
        cd iac_eks
        terraform destroy -auto-approve
        cd ..
        
        log_success "Recursos removidos com sucesso!"
    else
        log_warning "Limpeza cancelada pelo usuário."
    fi
}

show_usage() {
    echo "Uso: $0 [COMANDO]"
    echo ""
    echo "Comandos disponíveis:"
    echo "  deploy-all      Deploy completo (infraestrutura + aplicação)"
    echo "  deploy-infra    Deploy apenas da infraestrutura"
    echo "  deploy-app      Deploy apenas da aplicação"
    echo "  build-push      Build e push da imagem Docker"
    echo "  get-endpoints   Obter endpoints dos serviços"
    echo "  test            Executar testes básicos"
    echo "  cleanup         Remover todos os recursos"
    echo "  help            Mostrar esta mensagem"
}

# Menu principal
case "${1:-deploy-all}" in
    "deploy-all")
        check_prerequisites
        deploy_infrastructure
        configure_kubectl
        build_and_push_image
        deploy_application
        get_endpoints
        run_tests
        ;;
    "deploy-infra")
        check_prerequisites
        deploy_infrastructure
        configure_kubectl
        ;;
    "deploy-app")
        check_prerequisites
        configure_kubectl
        build_and_push_image
        deploy_application
        get_endpoints
        ;;
    "build-push")
        check_prerequisites
        build_and_push_image
        ;;
    "get-endpoints")
        get_endpoints
        ;;
    "test")
        run_tests
        ;;
    "cleanup")
        cleanup
        ;;
    "help"|"-h"|"--help")
        show_usage
        ;;
    *)
        log_error "Comando inválido: $1"
        show_usage
        exit 1
        ;;
esac