#!/bin/bash
# ============================================================
# 🚀 Docker Entrypoint — Script de démarrage du conteneur
# ============================================================
# Ce script s'exécute à CHAQUE démarrage du conteneur.
# Il prépare l'environnement avant de lancer l'application.
#
# 📚 CONCEPT : Entrypoint
# Contrairement aux commandes du Dockerfile qui s'exécutent au BUILD,
# ce script s'exécute au RUNTIME (quand le conteneur démarre).
# C'est l'endroit idéal pour les tâches qui dépendent de l'état
# actuel (migrations, vérification de fichiers, etc.)
# ============================================================

set -e  # Arrêter le script si une commande échoue

echo "🐳 ======================================"
echo "🐳  Démarrage du conteneur Calendar"
echo "🐳 ======================================"

# ============================================================
# 🔑 2. Vérification de la clé d'application
# ============================================================
# Laravel a besoin d'une clé pour chiffrer les cookies et sessions.
# Si elle n'est pas définie, on en génère une.
if ! grep -q "^APP_KEY=base64:" /var/www/html/.env 2>/dev/null; then
    echo "🔑 Génération de la clé d'application..."
    php artisan key:generate --force
fi

# ============================================================
# 🗄️ 3. Exécuter les migrations de base de données
# ============================================================
# --force est nécessaire en environnement de production.
# Les migrations créent/modifient les tables dans la base.
echo "🗄️  Exécution des migrations..."
php artisan migrate --force

# ============================================================
# ⚡ 4. Optimisations Laravel pour la production
# ============================================================
# Ces commandes mettent en cache la configuration, les routes
# et les vues pour des performances optimales.
echo "⚡ Optimisation du cache Laravel..."
php artisan config:cache
php artisan route:cache
php artisan view:cache

# ============================================================
# 📂 5. Permissions des dossiers
# ============================================================
# Laravel a besoin de pouvoir écrire dans storage/ et bootstrap/cache/
chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# ============================================================
# 🚀 6. Démarrage du serveur
# ============================================================
# php artisan serve lance le serveur de développement PHP intégré.
# --host=0.0.0.0 : écouter sur toutes les interfaces (nécessaire dans Docker)
# --port=80 : port HTTP standard
echo ""
echo "🚀 Serveur démarré sur http://0.0.0.0:80"
echo "📱 Accès depuis l'hôte : http://localhost:8080"
echo ""
exec php artisan serve --host=0.0.0.0 --port=80