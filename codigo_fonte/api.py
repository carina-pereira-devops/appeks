from flask import Flask
from flask import jsonify
from flask import request
import threading
import time
# instrumentação do Prometheus
from prometheus_client import start_http_server, Counter, Histogram, Gauge, generate_latest
from werkzeug.middleware.dispatcher import DispatcherMiddleware
from prometheus_client import make_wsgi_app
import random

app_name = 'comentarios'
app = Flask(app_name)
app.debug = True

comments = {}

# Métricas do Prometheus
REQUEST_COUNT = Counter(
    'app_requests_total', 
    'Total de requisições processadas',
    ['method', 'endpoint', 'status']
)

REQUEST_DURATION = Histogram(
    'app_request_duration_seconds',
    'Duração das requisições em segundos',
    ['method', 'endpoint']
)

COMMENTS_TOTAL = Gauge(
    'app_comments_total',
    'Total de comentários por content_id',
    ['content_id']
)

ACTIVE_CONNECTIONS = Gauge(
    'app_active_connections',
    'Conexões ativas'
)

@app.route('/')
def health_check():
    """Endpoint de health check"""
    start_time = time.time()
    
    response = jsonify({
        'status': 'healthy',
        'service': 'comentarios-api',
        'timestamp': time.time()
    })
    
    # Registrar métricas
    REQUEST_COUNT.labels(method='GET', endpoint='/', status='200').inc()
    REQUEST_DURATION.labels(method='GET', endpoint='/').observe(time.time() - start_time)
    
    return response

@app.route('/api/comment/new', methods=['POST'])
def api_comment_new():
    start_time = time.time()
    
    try:
        request_data = request.get_json()

        email = request_data['email']
        comment = request_data['comment']
        content_id = '{}'.format(request_data['content_id'])

        new_comment = {
                'email': email,
                'comment': comment,
                'timestamp': time.time()
                }

        if content_id in comments:
            comments[content_id].append(new_comment)
        else:
            comments[content_id] = [new_comment]

        # Atualizar métrica de total de comentários
        COMMENTS_TOTAL.labels(content_id=content_id).set(len(comments[content_id]))

        message = 'comment created and associated with content_id {}'.format(content_id)
        response = {
                'status': 'SUCCESS',
                'message': message,
                }
        
        # Registrar métricas de sucesso
        REQUEST_COUNT.labels(method='POST', endpoint='/api/comment/new', status='200').inc()
        REQUEST_DURATION.labels(method='POST', endpoint='/api/comment/new').observe(time.time() - start_time)
        
        return jsonify(response)
        
    except Exception as e:
        # Registrar métricas de erro
        REQUEST_COUNT.labels(method='POST', endpoint='/api/comment/new', status='500').inc()
        REQUEST_DURATION.labels(method='POST', endpoint='/api/comment/new').observe(time.time() - start_time)
        
        return jsonify({
            'status': 'ERROR',
            'message': str(e)
        }), 500

@app.route('/api/comment/list/<content_id>')
def api_comment_list(content_id):
    start_time = time.time()
    content_id = '{}'.format(content_id)

    if content_id in comments:
        REQUEST_COUNT.labels(method='GET', endpoint='/api/comment/list', status='200').inc()
        REQUEST_DURATION.labels(method='GET', endpoint='/api/comment/list').observe(time.time() - start_time)
        return jsonify(comments[content_id])
    else:
        message = 'content_id {} not found'.format(content_id)
        response = {
                'status': 'NOT-FOUND',
                'message': message,
                }
        REQUEST_COUNT.labels(method='GET', endpoint='/api/comment/list', status='404').inc()
        REQUEST_DURATION.labels(method='GET', endpoint='/api/comment/list').observe(time.time() - start_time)
        return jsonify(response), 404

def simulate_background_activity():
    """Simula atividade em background para gerar métricas"""
    while True:
        # Simula conexões ativas variáveis
        ACTIVE_CONNECTIONS.set(random.randint(1, 10))
        time.sleep(30)

if __name__ == '__main__':
    # Iniciar servidor de métricas do Prometheus na porta 7000
    start_http_server(7000)
    print("Servidor de métricas do Prometheus iniciado na porta 7000")
    
    # Iniciar thread para simular atividade em background
    background_thread = threading.Thread(target=simulate_background_activity)
    background_thread.daemon = True
    background_thread.start()
    
    # Iniciar aplicação Flask na porta 8000
    print("Iniciando aplicação Flask na porta 8000")
    app.run(host='0.0.0.0', port=8000, debug=False)
