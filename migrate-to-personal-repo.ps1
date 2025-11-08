# Script PowerShell para migrar o projeto para seu repositório pessoal
# Execute este script depois de criar um repositório vazio em github.com/peddepri/appeks

Write-Host "=== Migração para Repositório Pessoal ===" -ForegroundColor Green
Write-Host ""
Write-Host "ANTES de executar este script:" -ForegroundColor Yellow
Write-Host "1. Crie um repositório vazio em: https://github.com/peddepri/appeks"
Write-Host "2. NÃO inicialize com README, .gitignore ou LICENSE"
Write-Host ""
Read-Host "Repositório criado? Pressione ENTER para continuar..."

# Verificar se estamos no diretório correto
if (!(Test-Path "deploy.ps1")) {
    Write-Host "ERRO: Execute este script no diretório raiz do projeto appeks" -ForegroundColor Red
    exit 1
}

# Remover origin atual
Write-Host "Removendo remote origin atual..." -ForegroundColor Blue
git remote remove origin

# Adicionar seu repositório como origin
Write-Host "Adicionando seu repositório como origin..." -ForegroundColor Blue
git remote add origin https://github.com/peddepri/appeks.git

# Verificar remotes
Write-Host "Remotes configurados:" -ForegroundColor Blue
git remote -v

# Fazer push para seu repositório
Write-Host ""
Write-Host "Fazendo push para seu repositório..." -ForegroundColor Blue
git push -u origin feature/pri

# Criar e fazer push da branch main
Write-Host ""
Write-Host "Criando branch main..." -ForegroundColor Blue
git checkout -b main
git push -u origin main

# Voltar para feature/pri
git checkout feature/pri

Write-Host ""
Write-Host "✅ Migração concluída!" -ForegroundColor Green
Write-Host ""
Write-Host "Seu repositório está disponível em:" -ForegroundColor Cyan
Write-Host "https://github.com/peddepri/appeks"
Write-Host ""
Write-Host "Branches criadas:" -ForegroundColor Yellow
Write-Host "- main (branch principal)"
Write-Host "- feature/pri (suas modificações)"
Write-Host ""
Write-Host "Próximos passos:" -ForegroundColor Yellow
Write-Host "1. Acesse: https://github.com/peddepri/appeks"
Write-Host "2. Configure os secrets para CI/CD:"
Write-Host "   - AWS_ACCESS_KEY_ID"
Write-Host "   - AWS_SECRET_ACCESS_KEY"
Write-Host "3. Faça merge da feature/pri para main quando pronto"