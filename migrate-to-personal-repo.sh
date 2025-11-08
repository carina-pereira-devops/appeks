#!/bin/bash

# Script para migrar o projeto para seu repositório pessoal
# Execute este script depois de criar um repositório vazio em github.com/peddepri/appeks

echo "=== Migração para Repositório Pessoal ==="
echo ""
echo "ANTES de executar este script:"
echo "1. Crie um repositório vazio em: https://github.com/peddepri/appeks"
echo "2. NÃO inicialize com README, .gitignore ou LICENSE"
echo ""
read -p "Repositório criado? Pressione ENTER para continuar..."

# Verificar se estamos no diretório correto
if [ ! -f "deploy.sh" ]; then
    echo "ERRO: Execute este script no diretório raiz do projeto appeks"
    exit 1
fi

# Remover origin atual
echo "Removendo remote origin atual..."
git remote remove origin

# Adicionar seu repositório como origin
echo "Adicionando seu repositório como origin..."
git remote add origin https://github.com/peddepri/appeks.git

# Verificar remotes
echo "Remotes configurados:"
git remote -v

# Fazer push para seu repositório
echo ""
echo "Fazendo push para seu repositório..."
git push -u origin feature/pri

# Criar e fazer push da branch main
echo ""
echo "Criando branch main..."
git checkout -b main
git push -u origin main

# Voltar para feature/pri
git checkout feature/pri

echo ""
echo "✅ Migração concluída!"
echo ""
echo "Seu repositório está disponível em:"
echo "https://github.com/peddepri/appeks"
echo ""
echo "Branches criadas:"
echo "- main (branch principal)"
echo "- feature/pri (suas modificações)"
echo ""
echo "Próximos passos:"
echo "1. Acesse: https://github.com/peddepri/appeks"
echo "2. Configure os secrets para CI/CD:"
echo "   - AWS_ACCESS_KEY_ID"
echo "   - AWS_SECRET_ACCESS_KEY"
echo "3. Faça merge da feature/pri para main quando pronto"