import os
import sys

os.environ["CARNAG_DATABASE_URL"] = "sqlite://"
os.environ["CARNAG_ALLOWED_ORIGINS"] = "http://localhost:8000"
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import pytest

import app as app_module


@pytest.fixture
def client():
    app_module._rate_limit_hits.clear()
    with app_module.app.app_context():
        app_module.db.create_all()
        yield app_module.app.test_client()
        app_module.db.session.remove()
        app_module.db.drop_all()
