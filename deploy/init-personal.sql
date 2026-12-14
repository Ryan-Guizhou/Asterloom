\getenv app_password APP_PASSWORD
CREATE ROLE asterloom_app LOGIN PASSWORD :'app_password';
CREATE EXTENSION IF NOT EXISTS vector;
GRANT USAGE, CREATE ON SCHEMA public TO asterloom_app;
