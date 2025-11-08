import pytest
import json
import sys
import os

# Adicionar o diretório da aplicação ao path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'codigo_fonte'))

from api import app

@pytest.fixture
def client():
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def test_health_check(client):
    """Testa o endpoint de health check"""
    response = client.get('/')
    assert response.status_code == 200
    data = json.loads(response.data)
    assert data['status'] == 'healthy'
    assert data['service'] == 'comentarios-api'

def test_create_comment(client):
    """Testa a criação de um comentário"""
    comment_data = {
        'email': 'test@example.com',
        'comment': 'Este é um comentário de teste',
        'content_id': 1
    }
    
    response = client.post('/api/comment/new', 
                          data=json.dumps(comment_data),
                          content_type='application/json')
    
    assert response.status_code == 200
    data = json.loads(response.data)
    assert data['status'] == 'SUCCESS'

def test_list_comments(client):
    """Testa a listagem de comentários"""
    # Primeiro, criar um comentário
    comment_data = {
        'email': 'test@example.com',
        'comment': 'Comentário para teste de listagem',
        'content_id': 2
    }
    
    client.post('/api/comment/new', 
                data=json.dumps(comment_data),
                content_type='application/json')
    
    # Depois, listar os comentários
    response = client.get('/api/comment/list/2')
    assert response.status_code == 200
    data = json.loads(response.data)
    assert len(data) >= 1
    assert data[0]['email'] == 'test@example.com'

def test_list_nonexistent_comments(client):
    """Testa a listagem de comentários para content_id inexistente"""
    response = client.get('/api/comment/list/999')
    assert response.status_code == 404
    data = json.loads(response.data)
    assert data['status'] == 'NOT-FOUND'