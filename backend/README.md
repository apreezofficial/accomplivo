# Vanilla PHP API

PHP 8.2+, PDO MySQL. Import database/schema.sql into MySQL. Set DB_DSN, DB_USER and DB_PASSWORD in the server environment. Set document root to public/ and route requests to index.php. Use HTTPS and rate-limit registration/login at the reverse proxy before deployment.

Endpoints: POST /register, /login, /logout, /friends/request, /friends/accept; GET /me, /friends. Authenticated endpoints require Bearer token. This is an initial API, not deployed or integrated into SwiftUI yet. Email verification, account deletion, abuse prevention, friend discovery and cloud synchronization remain pending. Do not use in production before testing and hardening.
