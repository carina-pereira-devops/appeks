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

def test_create_comment_invalid_data(client):
    """Testa criação de comentário com dados inválidos"""
    invalid_data = {
        'email': 'test@example.com'
        # Faltando 'comment' e 'content_id'
    }
    
    response = client.post(
        '/api/comment/new',
        data=json.dumps(invalid_data),
        content_type='application/json'
    )
    
    assert response.status_code == 500
    data = json.loads(response.data)
    assert data['status'] == 'ERROR'

def test_multiple_comments_same_content_id(client):
    """Testa múltiplos comentários para o mesmo content_id"""
    content_id = 10
    comments = [
        {'email': 'user1@example.com', 'comment': 'First comment', 'content_id': content_id},
        {'email': 'user2@example.com', 'comment': 'Second comment', 'content_id': content_id},
        {'email': 'user3@example.com', 'comment': 'Third comment', 'content_id': content_id}
    ]
    
    # Criar múltiplos comentários
    for comment in comments:
        response = client.post(
            '/api/comment/new',
            data=json.dumps(comment),
            content_type='application/json'
        )
        assert response.status_code == 200
    
    # Verificar se todos foram salvos
    response = client.get(f'/api/comment/list/{content_id}')
    assert response.status_code == 200
    
    data = json.loads(response.data)
    assert len(data) >= 3
    
    # Verificar se os emails estão presentes
    emails = [comment['email'] for comment in data]
    assert 'user1@example.com' in emails
    assert 'user2@example.com' in emails
    assert 'user3@example.com' in emails

def test_comment_contains_timestamp(client):
    """Testa se comentários contêm timestamp"""
    comment_data = {
        'email': 'timestamp@example.com',
        'comment': 'Comment with timestamp',
        'content_id': 11
    }
    
    client.post(
        '/api/comment/new',
        data=json.dumps(comment_data),
        content_type='application/json'
    )
    
    response = client.get('/api/comment/list/11')
    data = json.loads(response.data)
    
    assert 'timestamp' in data[0]
    assert isinstance(data[0]['timestamp'], (int, float))