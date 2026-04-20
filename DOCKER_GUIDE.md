# 🐳 Guide Docker & DevOps — Application Calendar

> Ce guide t'apprend Docker pas à pas en utilisant notre application Calendar comme exemple concret.
> Chaque concept est expliqué avec des analogies simples et des schémas.

---

## 📖 Table des matières

1. [C'est quoi Docker ?](#-1-cest-quoi-docker-)
2. [Les concepts fondamentaux](#-2-les-concepts-fondamentaux)
3. [Notre Dockerfile expliqué ligne par ligne](#-3-notre-dockerfile-expliqué-ligne-par-ligne)
4. [Docker Compose expliqué](#-4-docker-compose-expliqué)
5. [Commandes essentielles](#-5-commandes-essentielles)
6. [Debugging — Quand ça ne marche pas](#-6-debugging--quand-ça-ne-marche-pas)
7. [Bonnes pratiques](#-7-bonnes-pratiques)
8. [Aller plus loin — CI/CD et production](#-8-aller-plus-loin--cicd-et-production)

---

## 🧠 1. C'est quoi Docker ?

### L'analogie du conteneur maritime 🚢

Imagine un **conteneur maritime** : peu importe ce qu'il contient (meubles, électronique, nourriture),
il a toujours la même forme et peut être transporté par n'importe quel bateau, camion ou train.

Docker fait la même chose pour les applications :
- Ton app + toutes ses dépendances = **un conteneur**
- Ce conteneur fonctionne **partout** : ton Mac, un serveur Linux, le cloud...
- Plus jamais "ça marche sur ma machine mais pas en production" !

### Le problème que Docker résout

```
SANS Docker :                        AVEC Docker :
┌──────────────┐                     ┌──────────────┐
│  Ton Mac     │                     │  Ton Mac     │
│  PHP 8.2     │                     │  ┌────────┐  │
│  Node 20     │                     │  │Container│  │
│  SQLite      │   "Marche chez      │  │ PHP 8.2│  │
│  Composer    │    moi, pas chez    │  │ Node 20│  │
│  npm         │    toi..." 😭       │  │ SQLite │  │
└──────────────┘                     │  │ etc... │  │
                                     │  └────────┘  │
┌──────────────┐                     └──────────────┘
│  Serveur     │                     ┌──────────────┐
│  PHP 8.1 ❌  │                     │  Serveur     │
│  Node 16 ❌  │                     │  ┌────────┐  │
│  MySQL ❌    │                     │  │ MÊME   │  │
│  ???         │                     │  │Container│  │
└──────────────┘                     │  │ = MÊME │  │
                                     │  │ résultat│ │
                                     │  └────────┘  │
                                     └──────────────┘
```

---

## 📦 2. Les concepts fondamentaux

### 2.1 Image vs Conteneur

| Concept | Analogie | Description |
|---------|----------|-------------|
| **Image** | 📋 Recette de cuisine | Un template en lecture seule. Contient l'OS, les dépendances, le code. |
| **Conteneur** | 🍰 Le gâteau | Une instance en cours d'exécution d'une image. On peut en lancer plusieurs à partir de la même image. |
| **Dockerfile** | 📝 Les instructions de la recette | Le fichier texte qui décrit comment construire l'image. |
| **Registry** | 📚 Le livre de recettes | Un dépôt d'images (Docker Hub, GitHub Container Registry). |

```
Dockerfile  ──build──▶  Image  ──run──▶  Conteneur(s)
  (recette)              (template)       (instances)
```

### 2.2 Layers (Couches)

Une image Docker est composée de **couches empilées**. Chaque instruction `RUN`, `COPY`, `ADD` du
Dockerfile crée une nouvelle couche.

```
┌─────────────────────────────┐
│  ENTRYPOINT (démarrage)     │  ← Couche 6
├─────────────────────────────┤
│  COPY du code source        │  ← Couche 5
├─────────────────────────────┤
│  composer install           │  ← Couche 4
├─────────────────────────────┤
│  Extensions PHP installées  │  ← Couche 3
├─────────────────────────────┤
│  apt-get install            │  ← Couche 2
├─────────────────────────────┤
│  Image de base PHP 8.2      │  ← Couche 1
└─────────────────────────────┘
```

**Pourquoi c'est important ?** Docker **cache** chaque couche. Si tu modifies ton code PHP mais pas
`composer.json`, Docker réutilise les couches 1-4 depuis le cache. Seules les couches 5-6 sont
reconstruites → **build beaucoup plus rapide** !

### 2.3 Volumes (Persistance)

Par défaut, les données dans un conteneur sont **éphémères** : elles disparaissent quand le
conteneur est supprimé. Les **volumes** permettent de persister les données.

```
Machine hôte                    Conteneur
┌──────────────┐               ┌──────────────┐
│              │               │              │
│  volume/     │◄─── monté ───▶│  /database/  │
│  sqlite-data │               │              │
│              │               │              │
└──────────────┘               └──────────────┘

Le conteneur peut être détruit et recréé,
les données dans le volume RESTENT !
```

### 2.4 Port Mapping

Les conteneurs sont **isolés** du réseau de ta machine. Le port mapping crée un pont :

```
Ton navigateur                Machine hôte              Conteneur
     │                            │                         │
     │  localhost:8080            │  port 8080              │  port 80
     │ ────────────────▶          │ ─────────────▶          │
     │                            │                         │
     │        "8080:80" dans docker-compose.yml             │
```

---

## 🔍 3. Notre Dockerfile expliqué ligne par ligne

### Architecture Multi-Stage

Notre Dockerfile utilise un **multi-stage build**. Voici pourquoi :

```
Stage 1 (build) :                    Stage 2 (production) :
┌─────────────────────┐              ┌─────────────────────┐
│  Node.js 20         │              │  PHP 8.2            │
│  npm                │  ──copie──▶  │  Extensions PHP     │
│  Vite               │  les assets  │  Composer           │
│  Tailwind CSS       │  compilés    │  Code Laravel       │
│  package.json       │              │  Assets compilés ✅  │
│  Code source CSS/JS │              │                     │
│                     │              │  ❌ PAS de Node.js   │
│  ~500 MB            │              │  ❌ PAS de npm       │
└─────────────────────┘              │  ~300 MB            │
   ↑ Temporaire,                     └─────────────────────┘
   supprimé après                       ↑ Image finale,
   le build                             déployée en prod
```

### Stage 1 : Build des assets

```dockerfile
# Image Node.js légère (Alpine Linux)
FROM node:20-alpine AS build

# Répertoire de travail dans le conteneur
WORKDIR /app

# Copier SEULEMENT les fichiers de dépendances d'abord
# → Optimisation du cache Docker
COPY package.json package-lock.json ./
RUN npm ci          # "ci" = install propre depuis le lockfile

# Puis copier le code source
COPY resources ./resources
COPY vite.config.js tailwind.config.js postcss.config.js ./

# Compiler les assets
RUN npm run build   # → produit public/build/
```

**Pourquoi `npm ci` et pas `npm install` ?**
- `npm ci` est plus fiable : il se base sur `package-lock.json` (versions exactes)
- Il supprime `node_modules` existant avant d'installer
- Plus rapide dans un contexte Docker/CI car pas de résolution de versions

### Stage 2 : Image de production

```dockerfile
FROM php:8.2-cli

# Installer les dépendances système + extensions PHP en UNE commande
RUN apt-get update && apt-get install -y --no-install-recommends \
    libzip-dev zip unzip libsqlite3-dev libonig-dev libcurl4-openssl-dev \
    && docker-php-ext-install zip pdo_sqlite mbstring curl \
    && rm -rf /var/lib/apt/lists/*    # ← Nettoyage du cache APT

# Récupérer Composer depuis l'image officielle
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Installer les dépendances PHP (même technique de cache que npm)
COPY composer.json composer.lock ./
RUN composer install --optimize-autoloader --no-dev --no-scripts

# Copier le code source
COPY . .

# 🔑 Récupérer les assets compilés depuis le Stage 1
COPY --from=build /app/public/build ./public/build

# Configurer l'application
COPY .env.example .env
RUN php artisan key:generate

EXPOSE 80
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
```

---

## 🎼 4. Docker Compose expliqué

### Pourquoi Docker Compose ?

Sans Docker Compose, il faudrait taper :
```bash
docker build -t calendar-app .
docker run -d \
  --name calendar-app \
  -p 8080:80 \
  -v sqlite-data:/var/www/html/database \
  -v storage-data:/var/www/html/storage/app \
  -e APP_NAME=Calendar \
  -e APP_ENV=production \
  -e GOOGLE_CLIENT_ID=xxx \
  --restart unless-stopped \
  calendar-app
```

Avec Docker Compose, tout est dans un fichier `docker-compose.yml` et tu tapes juste :
```bash
docker compose up -d
```

### Structure du docker-compose.yml

```yaml
services:
  app:                          # Nom du service
    build: .                    # Construire depuis le Dockerfile local
    container_name: calendar-app
    ports:
      - "8080:80"               # Host:Container
    volumes:
      - sqlite-data:/var/www/html/database    # Données persistées
      - storage-data:/var/www/html/storage/app
    environment:                # Variables d'environnement
      - APP_ENV=production
      - GOOGLE_CLIENT_ID=${GOOGLE_CLIENT_ID:-}
    restart: unless-stopped     # Redémarrage automatique
    healthcheck:                # Vérification de santé
      test: ["CMD", "curl", "-f", "http://localhost:80"]
      interval: 30s

volumes:
  sqlite-data:                  # Volume nommé pour la base de données
  storage-data:                 # Volume nommé pour les fichiers
```

---

## 🛠️ 5. Commandes essentielles

### Cycle de vie basique

```bash
# 🔨 Construire l'image (première fois ou après modification du Dockerfile)
docker compose build

# 🚀 Démarrer l'application
docker compose up -d          # -d = detached (en arrière-plan)

# 👀 Voir les logs
docker compose logs -f        # -f = follow (temps réel)

# ⏹️ Arrêter l'application
docker compose down

# 🔄 Reconstruire ET redémarrer (après changement de code)
docker compose up -d --build
```

### Inspection et debugging

```bash
# 📦 Lister les conteneurs en cours
docker ps

# 🔍 Lister TOUS les conteneurs (y compris arrêtés)
docker ps -a

# 🖥️ Ouvrir un terminal DANS le conteneur
docker compose exec app bash

# 📊 Voir l'utilisation des ressources (CPU, RAM)
docker stats

# 🏥 Voir l'état de santé du conteneur
docker inspect calendar-app | grep -A 10 "Health"

# 📋 Voir les détails d'une image
docker images
```

### Gestion des données

```bash
# 📦 Lister les volumes
docker volume ls

# 🔍 Inspecter un volume (voir où il est stocké sur la machine)
docker volume inspect calendar_sqlite-data

# ⚠️ Supprimer les conteneurs ET les volumes (PERTE DE DONNÉES !)
docker compose down -v

# 🧹 Nettoyer les images inutilisées (libérer de l'espace disque)
docker system prune
```

### Commandes Laravel dans Docker

```bash
# Exécuter artisan dans le conteneur
docker compose exec app php artisan migrate
docker compose exec app php artisan tinker
docker compose exec app php artisan route:list

# Exécuter Composer dans le conteneur
docker compose exec app composer require package/name
```

---

## 🔧 6. Debugging — Quand ça ne marche pas

### Problème : Le conteneur ne démarre pas

```bash
# 1. Vérifier les logs de démarrage
docker compose logs app

# 2. Vérifier le statut
docker compose ps

# 3. Essayer de démarrer en mode interactif (sans -d)
docker compose up    # Les erreurs s'affichent directement
```

### Problème : "Permission denied" sur storage/

```bash
# Entrer dans le conteneur et corriger les permissions
docker compose exec app bash
chmod -R 775 storage bootstrap/cache
```

### Problème : Le build échoue

```bash
# Reconstruire sans cache (force la reconstruction de chaque couche)
docker compose build --no-cache

# Voir les détails du build (mode verbose)
docker compose build --progress=plain
```

### Problème : L'app répond mais les assets ne chargent pas

```bash
# Vérifier que les assets sont bien compilés
docker compose exec app ls -la public/build/

# Si le dossier est vide, le multi-stage build a échoué
# Reconstruire l'image
docker compose build --no-cache
```

### Problème : Les données sont perdues après redémarrage

```bash
# Vérifier que les volumes sont bien montés
docker compose exec app ls -la database/
docker volume ls | grep calendar
```

---

## ✅ 7. Bonnes pratiques

### 7.1 Sécurité

| Règle | Pourquoi | Comment |
|-------|----------|---------|
| **Ne JAMAIS mettre de secrets dans le Dockerfile** | L'image peut être partagée ou inspectée | Utiliser les variables d'env ou `.env` |
| **Le `.env` ne doit JAMAIS être dans l'image** | Contient les mots de passe, clés API | Listé dans `.dockerignore` |
| **Utiliser `.dockerignore`** | Exclure les fichiers sensibles et inutiles | Voir notre `.dockerignore` |
| **Minimiser les paquets installés** | Réduit la surface d'attaque | `--no-install-recommends` |

### 7.2 Performance

| Règle | Impact | Exemple |
|-------|--------|---------|
| **Optimiser l'ordre des COPY** | ⬆️ Cache Docker plus efficace | Copier `package.json` avant le code source |
| **Multi-stage build** | ⬇️ Image ~50% plus petite | Séparer build et runtime |
| **Regrouper les RUN** | ⬇️ Moins de couches | `RUN cmd1 && cmd2 && cmd3` |
| **Nettoyer les caches** | ⬇️ Image plus légère | `rm -rf /var/lib/apt/lists/*` |
| **Utiliser Alpine quand possible** | ⬇️ Image de base plus légère | `node:20-alpine` au lieu de `node:20` |

### 7.3 Le fichier .dockerignore

Tout comme `.gitignore` exclut des fichiers de Git, `.dockerignore` exclut des fichiers du
**contexte de build Docker**. Résultat :
- Build plus rapide (moins de fichiers à envoyer au daemon Docker)
- Image plus petite (pas de `node_modules`, `.git`, etc.)
- Plus sécurisé (pas de `.env` ni de secrets dans l'image)

---

## 🚀 8. Aller plus loin — CI/CD et production

### 8.1 Architecture de déploiement typique

```
Developer          GitHub            CI/CD              Production
   │                  │                │                    │
   │  git push        │                │                    │
   │ ───────────────▶ │                │                    │
   │                  │  webhook       │                    │
   │                  │ ──────────────▶│                    │
   │                  │                │  docker build      │
   │                  │                │  docker push       │
   │                  │                │ ──────────────────▶│
   │                  │                │                    │  docker pull
   │                  │                │                    │  docker run
```

### 8.2 Registre d'images (Registry)

En production, tu ne builds pas l'image sur le serveur. Tu la push vers un **registry** :

```bash
# Push vers Docker Hub
docker tag calendar-app:latest username/calendar-app:latest
docker push username/calendar-app:latest

# Sur le serveur de production
docker pull username/calendar-app:latest
docker compose up -d
```

### 8.3 Exemple de pipeline CI/CD (GitHub Actions)

```yaml
# .github/workflows/deploy.yml
name: Build & Deploy

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Build Docker Image
        run: docker build -t my-app:${{ github.sha }} .
      
      - name: Push to Registry
        run: |
          docker tag my-app:${{ github.sha }} registry/my-app:latest
          docker push registry/my-app:latest
      
      - name: Deploy to Server
        run: ssh user@server "docker pull registry/my-app:latest && docker compose up -d"
```

### 8.4 Passer à la production (Nginx + PHP-FPM)

Pour une application en production réelle, on remplacerait `php artisan serve` par
**Nginx + PHP-FPM**, qui est beaucoup plus performant :

```yaml
# docker-compose.prod.yml (exemple pour plus tard)
services:
  app:
    build: .
    # Utiliserait PHP-FPM au lieu de artisan serve
    
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/conf.d/default.conf
    depends_on:
      - app
```

---

## 📝 Aide-mémoire rapide

```
┌──────────────────────────────────────────────────────────┐
│                   DOCKER CHEAT SHEET                     │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  🔨 BUILD                                                │
│  docker compose build          Construire l'image        │
│  docker compose build --no-cache  Sans cache             │
│                                                          │
│  🚀 RUN                                                  │
│  docker compose up -d          Démarrer (background)     │
│  docker compose up             Démarrer (foreground)     │
│  docker compose down           Arrêter                   │
│  docker compose restart        Redémarrer                │
│                                                          │
│  👀 MONITOR                                              │
│  docker compose logs -f        Logs en temps réel        │
│  docker compose ps             État des conteneurs       │
│  docker stats                  CPU/RAM                   │
│                                                          │
│  🔍 DEBUG                                                │
│  docker compose exec app bash  Terminal dans conteneur   │
│  docker inspect <container>    Détails du conteneur      │
│                                                          │
│  🧹 CLEAN                                                │
│  docker system prune           Nettoyer tout             │
│  docker compose down -v        Supprimer + volumes       │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

---

> **🎯 Maintenant, lance l'app avec :**
> ```bash
> docker compose up -d --build
> ```
> Puis ouvre http://localhost:8080 🚀
