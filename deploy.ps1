# Script de deploy para EKS com Observabilidade - Windows PowerShell
# Autor: Carina Pereira DevOps

param(
    [Parameter(Position=0)]
    [string]$Command = "deploy-all"
)

# Variáveis
$AWS_REGION = if ($env:AWS_REGION) { $env:AWS_REGION } else { "us-east-1" }
$CLUSTER_NAME = if ($env:CLUSTER_NAME) { $env:CLUSTER_NAME } else { "ekspp-cluster" }
$ECR_REPOSITORY = if ($env:ECR_REPOSITORY) { $env:ECR_REPOSITORY } else { "dvps" }

# Funções auxiliares
function Write-LogInfo {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Blue
}

function Write-LogSuccess {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-LogWarning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-LogError {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Test-Prerequisites {
    Write-LogInfo "Verificando pré-requisitos..."
    
    # Verificar AWS CLI
    if (!(Get-Command aws -ErrorAction SilentlyContinue)) {
        Write-LogError "AWS CLI não encontrado. Instale: https://aws.amazon.com/cli/"
        exit 1
    }
    
    # Verificar Terraform
    if (!(Get-Command terraform -ErrorAction SilentlyContinue)) {
        Write-LogError "Terraform não encontrado. Instale: https://terraform.io/downloads.html"
        exit 1
    }
    
    # Verificar kubectl
    if (!(Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-LogError "kubectl não encontrado. Instale: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    }
    
    # Verificar Docker (opcional)
    if (!(Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-LogWarning "Docker não encontrado. Necessário para build local da imagem."
    }
    
    # Verificar credenciais AWS
    try {
        aws sts get-caller-identity *>$null
    } catch {
        Write-LogError "Credenciais AWS não configuradas. Execute: aws configure"
        exit 1
    }
    
    Write-LogSuccess "Pré-requisitos verificados com sucesso!"
}

function Deploy-Infrastructure {
    Write-LogInfo "Iniciando deploy da infraestrutura..."
    
    Set-Location iac_eks
    
    # Inicializar Terraform
    Write-LogInfo "Inicializando Terraform..."
    terraform init
    
    # Validar configuração
    Write-LogInfo "Validando configuração Terraform..."
    terraform validate
    
    # Planejar deploy
    Write-LogInfo "Gerando plano Terraform..."
    terraform plan -out=tfplan
    
    # Confirmar deploy
    $response = Read-Host "Deseja aplicar as mudanças? (y/N)"
    if ($response -eq "y" -or $response -eq "Y") {
        Write-LogInfo "Aplicando infraestrutura..."
        terraform apply tfplan
        Write-LogSuccess "Infraestrutura criada com sucesso!"
    } else {
        Write-LogWarning "Deploy cancelado pelo usuário."
        exit 0
    }
    
    Set-Location ..
}

function Configure-Kubectl {
    Write-LogInfo "Configurando kubectl..."
    
    # Atualizar kubeconfig
    aws eks update-kubeconfig --name $CLUSTER_NAME --region $AWS_REGION
    
    # Verificar conectividade
    Write-LogInfo "Verificando conectividade com o cluster..."
    kubectl get nodes
    
    Write-LogSuccess "kubectl configurado com sucesso!"
}

function Build-AndPushImage {
    Write-LogInfo "Fazendo build e push da imagem Docker..."
    
    # Obter account ID
    $ACCOUNT_ID = (aws sts get-caller-identity --query Account --output text)
    $ECR_URI = "$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
    
    # Login no ECR
    Write-LogInfo "Fazendo login no ECR..."
    $loginToken = aws ecr get-login-password --region $AWS_REGION
    $loginToken | docker login --username AWS --password-stdin $ECR_URI
    
    # Verificar se repositório existe, se não, criar
    try {
        aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $AWS_REGION *>$null
    } catch {
        Write-LogInfo "Criando repositório ECR..."
        aws ecr create-repository --repository-name $ECR_REPOSITORY --region $AWS_REGION
    }
    
    # Build da imagem
    Write-LogInfo "Fazendo build da imagem..."
    docker build -t "$ECR_URI/${ECR_REPOSITORY}:latest" .
    
    # Push da imagem
    Write-LogInfo "Enviando imagem para ECR..."
    docker push "$ECR_URI/${ECR_REPOSITORY}:latest"
    
    # Atualizar manifests com a nova imagem
    Write-LogInfo "Atualizando manifests Kubernetes..."
    $content = Get-Content "infra_artefatos\app\app.yaml" -Raw
    $content = $content -replace "535002861869.dkr.ecr.us-east-1.amazonaws.com/dvps:latest", "$ECR_URI/${ECR_REPOSITORY}:latest"
    Set-Content "infra_artefatos\app\app.yaml" $content
    
    Write-LogSuccess "Imagem construída e enviada com sucesso!"
}

function Deploy-Application {
    Write-LogInfo "Fazendo deploy da aplicação..."
    
    # Aplicar manifests
    Write-LogInfo "Aplicando manifests Kubernetes..."
    kubectl apply -f infra_artefatos\app\app.yaml
    kubectl apply -f infra_artefatos\app\servicemonitor.yaml
    
    # Aguardar rollout
    Write-LogInfo "Aguardando deploy da aplicação..."
    kubectl rollout status deployment/python-app -n app --timeout=300s
    
    # Verificar status
    Write-LogInfo "Verificando status da aplicação..."
    kubectl get pods -n app
    kubectl get services -n app
    
    Write-LogSuccess "Aplicação deployada com sucesso!"
}

function Get-Endpoints {
    Write-LogInfo "Obtendo endpoints dos serviços..."
    
    Write-Host "`n=== ENDPOINTS DOS SERVIÇOS ===" -ForegroundColor Green
    
    # Aplicação
    try {
        $APP_ENDPOINT = kubectl get svc -n app python-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>$null
        if (!$APP_ENDPOINT) { $APP_ENDPOINT = "Aguardando..." }
    } catch {
        $APP_ENDPOINT = "Aguardando..."
    }
    Write-Host "Aplicação (API): http://$APP_ENDPOINT:8000" -ForegroundColor Blue
    Write-Host "Aplicação (Métricas): http://$APP_ENDPOINT:7000/metrics" -ForegroundColor Blue
    
    # Prometheus
    try {
        $PROMETHEUS_ENDPOINT = kubectl get svc -n observability prometheus-stack-kube-prom-prometheus -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>$null
        if (!$PROMETHEUS_ENDPOINT) { $PROMETHEUS_ENDPOINT = "Aguardando..." }
    } catch {
        $PROMETHEUS_ENDPOINT = "Aguardando..."
    }
    Write-Host "Prometheus: http://$PROMETHEUS_ENDPOINT:9090" -ForegroundColor Blue
    
    # Grafana
    try {
        $GRAFANA_ENDPOINT = kubectl get svc -n observability prometheus-stack-grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>$null
        if (!$GRAFANA_ENDPOINT) { $GRAFANA_ENDPOINT = "Aguardando..." }
    } catch {
        $GRAFANA_ENDPOINT = "Aguardando..."
    }
    Write-Host "Grafana: http://$GRAFANA_ENDPOINT:3000" -ForegroundColor Blue
    Write-Host "Grafana Login: admin / admin123" -ForegroundColor Blue
    
    Write-Host "`nNota: Os Load Balancers podem demorar alguns minutos para ficarem disponíveis." -ForegroundColor Yellow
    
    # Salvar endpoints em arquivo
    @"
=== ENDPOINTS DOS SERVIÇOS ===

Aplicação (API): http://$APP_ENDPOINT:8000
Aplicação (Métricas): http://$APP_ENDPOINT:7000/metrics
Prometheus: http://$PROMETHEUS_ENDPOINT:9090  
Grafana: http://$GRAFANA_ENDPOINT:3000 (admin / admin123)

Comandos úteis:
- Health Check: curl http://$APP_ENDPOINT:8000/
- Métricas: curl http://$APP_ENDPOINT:7000/metrics
- Exemplo POST: curl -sv $APP_ENDPOINT:8000/api/comment/new -X POST -H 'Content-Type: application/json' -d '{\"email\":\"test@example.com\",\"comment\":\"Hello World!\",\"content_id\":1}'
"@ | Out-File -FilePath "endpoints.txt" -Encoding UTF8
    
    Write-LogSuccess "Endpoints salvos em endpoints.txt"
}

function Invoke-Tests {
    Write-LogInfo "Executando testes..."
    
    # Aguardar aplicação ficar disponível
    Write-LogInfo "Aguardando aplicação ficar disponível..."
    kubectl wait --for=condition=ready pod -l app=python-app -n app --timeout=300s
    
    # Port forward para testes locais
    Write-LogInfo "Configurando port-forward para testes..."
    $portForwardJob = Start-Job -ScriptBlock { kubectl port-forward -n app svc/python-service 8080:8000 }
    
    Start-Sleep -Seconds 10
    
    # Executar testes básicos
    Write-LogInfo "Executando testes básicos..."
    
    # Health check
    try {
        $healthResponse = Invoke-RestMethod -Uri "http://localhost:8080/" -Method Get
        if ($healthResponse.status -eq "healthy") {
            Write-LogSuccess "Health check: OK"
        } else {
            Write-LogError "Health check: FAIL"
        }
    } catch {
        Write-LogError "Health check: FAIL"
    }
    
    # Teste de criação de comentário
    try {
        $commentData = @{
            email = "test@example.com"
            comment = "Test comment"
            content_id = 1
        } | ConvertTo-Json
        
        $createResponse = Invoke-RestMethod -Uri "http://localhost:8080/api/comment/new" -Method Post -Body $commentData -ContentType "application/json"
        if ($createResponse.status -eq "SUCCESS") {
            Write-LogSuccess "Criação de comentário: OK"
        } else {
            Write-LogError "Criação de comentário: FAIL"
        }
    } catch {
        Write-LogError "Criação de comentário: FAIL"
    }
    
    # Teste de listagem
    try {
        $listResponse = Invoke-RestMethod -Uri "http://localhost:8080/api/comment/list/1" -Method Get
        if ($listResponse[0].email -eq "test@example.com") {
            Write-LogSuccess "Listagem de comentários: OK"
        } else {
            Write-LogError "Listagem de comentários: FAIL"
        }
    } catch {
        Write-LogError "Listagem de comentários: FAIL"
    }
    
    # Parar port-forward
    Stop-Job $portForwardJob -ErrorAction SilentlyContinue
    Remove-Job $portForwardJob -ErrorAction SilentlyContinue
    
    Write-LogSuccess "Testes concluídos!"
}

function Invoke-Cleanup {
    Write-LogInfo "Iniciando limpeza de recursos..."
    
    $response = Read-Host "Deseja remover TODA a infraestrutura? (y/N)"
    if ($response -eq "y" -or $response -eq "Y") {
        # Remover aplicação
        Write-LogInfo "Removendo aplicação..."
        kubectl delete -f infra_artefatos\app\ 2>$null
        
        # Remover infraestrutura
        Write-LogInfo "Removendo infraestrutura..."
        Set-Location iac_eks
        terraform destroy -auto-approve
        Set-Location ..
        
        Write-LogSuccess "Recursos removidos com sucesso!"
    } else {
        Write-LogWarning "Limpeza cancelada pelo usuário."
    }
}

function Show-Usage {
    Write-Host "Uso: .\deploy.ps1 [COMANDO]"
    Write-Host ""
    Write-Host "Comandos disponíveis:"
    Write-Host "  deploy-all      Deploy completo (infraestrutura + aplicação)"
    Write-Host "  deploy-infra    Deploy apenas da infraestrutura"
    Write-Host "  deploy-app      Deploy apenas da aplicação"
    Write-Host "  build-push      Build e push da imagem Docker"
    Write-Host "  get-endpoints   Obter endpoints dos serviços"
    Write-Host "  test            Executar testes básicos"
    Write-Host "  cleanup         Remover todos os recursos"
    Write-Host "  help            Mostrar esta mensagem"
}

# Menu principal
switch ($Command) {
    "deploy-all" {
        Test-Prerequisites
        Deploy-Infrastructure
        Configure-Kubectl
        Build-AndPushImage
        Deploy-Application
        Get-Endpoints
        Invoke-Tests
    }
    "deploy-infra" {
        Test-Prerequisites
        Deploy-Infrastructure
        Configure-Kubectl
    }
    "deploy-app" {
        Test-Prerequisites
        Configure-Kubectl
        Build-AndPushImage
        Deploy-Application
        Get-Endpoints
    }
    "build-push" {
        Test-Prerequisites
        Build-AndPushImage
    }
    "get-endpoints" {
        Get-Endpoints
    }
    "test" {
        Invoke-Tests
    }
    "cleanup" {
        Invoke-Cleanup
    }
    "help" {
        Show-Usage
    }
    default {
        Write-LogError "Comando inválido: $Command"
        Show-Usage
        exit 1
    }
}