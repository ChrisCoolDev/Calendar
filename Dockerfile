# ============================================================
# 🐳 DOCKERFILE — Application Calendar (Laravel 11)
# ============================================================
# Ce Dockerfile utilise un "multi-stage build" :
#   1. Stage "build"   → Compile les assets frontend (Vite + Tailwind)
#   2. Stage "production" → Image finale légère avec PHP uniquement
#
# 📚 CONCEPT CLÉ : Multi-Stage Build
# ------------------------------------
# Au lieu de garder Node.js dans l'image finale (inutile en production),
# on compile les assets dans un premier conteneur temporaire, puis on
# copie UNIQUEMENT les fichiers compilés dans l'image finale.
# Résultat : image ~50% plus légère !
# ============================================================


# ============================================================
# 🔨 STAGE 1 : BUILD DES ASSETS FRONTEND
# ============================================================
# On utilise une image Node.js pour compiler Tailwind CSS et Vite.
# Cette image ne sera PAS dans le résultat final.
# "AS build" donne un nom à ce stage pour qu'on puisse le référencer.

FROM node:20-alpine AS build

# 📚 CONCEPT : WORKDIR
# Définit le répertoire de travail dans le conteneur.
# Toutes les commandes suivantes s'exécuteront depuis ce dossier.
# C'est comme faire un "cd /app" au début.
WORKDIR /app

# 📚 CONCEPT : Optimisation du cache Docker (Docker Layer Caching)
# On copie d'ABORD les fichiers de dépendances (package.json),
# puis on installe. Si le code source change mais pas les dépendances,
# Docker réutilise le cache de cette couche → build plus rapide !
COPY package.json package-lock.json ./
RUN npm ci

# Maintenant on copie le reste du code source
COPY resources ./resources
COPY vite.config.js tailwind.config.js postcss.config.js ./

# Compiler les assets (Tailwind CSS + JS via Vite)
# "npm run build" exécute "vite build" qui produit les fichiers
# optimisés dans le dossier public/build/
RUN npm run build


# ============================================================
# 🚀 STAGE 2 : IMAGE DE PRODUCTION (PHP)
# ============================================================
# On repart d'une image PHP propre sans Node.js.
# C'est cette image qui sera déployée.

FROM php:8.2-cli

# 📚 CONCEPT : Labels (Métadonnées)
# Les labels ajoutent des informations à l'image (auteur, description).
# Ils n'affectent pas le fonctionnement mais aident à documenter.
LABEL maintainer="Christian"
LABEL description="Calendar App — Laravel 11 + Livewire + Tailwind"

# ============================================================
# 📦 Installation des dépendances système et extensions PHP
# ============================================================
# 📚 CONCEPT : Regrouper les commandes RUN
# Chaque instruction RUN crée une "couche" (layer) dans l'image.
# En regroupant les commandes avec && on réduit le nombre de couches
# et la taille finale de l'image. Le "rm -rf /var/lib/apt/lists/*"
# à la fin supprime le cache APT pour alléger encore l'image.

RUN apt-get update && apt-get install -y --no-install-recommends \
    # libzip-dev : nécessaire pour l'extension PHP zip
    libzip-dev \
    # zip/unzip : pour Composer et la manipulation d'archives
    zip \
    unzip \
    # libsqlite3-dev : driver SQLite pour PHP (notre base de données)
    libsqlite3-dev \
    # libpq-dev : driver PostgreSQL pour PHP (pour Render)
    libpq-dev \
    # libonig-dev : nécessaire pour l'extension PHP mbstring (Unicode)
    libonig-dev \
    # libcurl4-openssl-dev : nécessaire pour l'extension PHP curl
    libcurl4-openssl-dev \
    # Nettoyage du cache APT pour réduire la taille de l'image
    && docker-php-ext-install zip pdo_sqlite pdo_pgsql mbstring curl \
    && rm -rf /var/lib/apt/lists/*

# 📚 CONCEPT : COPY --from (Copie entre stages)
# On récupère Composer depuis l'image officielle.
# C'est plus propre que de le télécharger manuellement.
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Définir le répertoire de travail
WORKDIR /var/www/html

# ============================================================
# 📦 Installation des dépendances PHP (Composer)
# ============================================================
# Même technique de cache que pour npm : on copie d'abord
# composer.json/lock, on installe, puis on copie le reste.
COPY composer.json composer.lock ./
RUN composer install --optimize-autoloader --no-dev --no-scripts --no-interaction

# ============================================================
# 📋 Copie du code source de l'application
# ============================================================
COPY . .

# 📚 CONCEPT : COPY --from (Copie depuis un autre stage)
# On récupère les assets compilés depuis le Stage 1 (build).
# Node.js n'est PAS inclus dans cette image — seulement les
# fichiers CSS/JS compilés !
COPY --from=build /app/public/build ./public/build

# Finaliser l'installation de Composer (scripts post-install)
RUN composer dump-autoload --optimize

# ============================================================
# ⚙️ Configuration de l'application
# ============================================================

# Créer le fichier .env depuis le template
COPY .env.example .env

# Générer la clé de chiffrement Laravel
# (utilisée pour les cookies, sessions, etc.)
RUN php artisan key:generate

# Préparer les dossiers de stockage avec les bonnes permissions
RUN mkdir -p storage/logs \
    storage/framework/cache/data \
    storage/framework/sessions \
    storage/framework/views \
    bootstrap/cache \
    database \
    && chmod -R 775 storage bootstrap/cache database

# ============================================================
# 🚪 Point d'entrée et exposition du port
# ============================================================

# Copier le script de démarrage
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# 📚 CONCEPT : EXPOSE
# Indique quel port le conteneur écoute. C'est purement documentaire,
# le vrai mapping de port se fait avec "docker run -p" ou docker-compose.
EXPOSE 80

# 📚 CONCEPT : ENTRYPOINT vs CMD
# ENTRYPOINT : la commande qui s'exécute TOUJOURS au démarrage.
# CMD : les arguments par défaut passés à ENTRYPOINT.
# ENTRYPOINT est plus strict (ne peut pas être remplacé facilement),
# ce qui est bien pour un script d'initialisation.
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]