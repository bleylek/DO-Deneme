import pytest
from app import app

def test_home_page():
    """Ana sayfa testi."""
    with app.test_client() as client:
        response = client.get('/')
        assert response.status_code == 200
        assert "Merhaba!" in response.data.decode('utf-8')

def test_health_check():
    """Sağlık kontrolü endpoint testi."""
    with app.test_client() as client:
        response = client.get('/healthz')
        assert response.status_code == 200
        assert response.json == {"status": "ok"}
