# 🚀 Déployer Calendar sur Render.com

Render est l'une des plateformes cloud les plus simples pour déployer une application Docker.
Avec le fichier `render.yaml` que nous avons créé, le déploiement est **100% automatisé**.

## Étapes de déploiement

### 1. Pousser ton code sur GitHub
Assure-toi que ton code (avec le `Dockerfile` et le `render.yaml`) est poussé sur un repository GitHub (privé ou public).

### 2. Connecter Render
1. Va sur [Render.com](https://render.com) et crée un compte (avec GitHub).
2. Va dans le **Dashboard**, clique sur **New +** et sélectionne **Blueprint**.
3. Connecte ton compte GitHub et sélectionne le repository `Calendar`.

### 3. Laisser la magie opérer
Render va détecter le fichier `render.yaml` et va **automatiquement** :
- Créer une base de données PostgreSQL.
- Créer le Web Service (Docker).
- Lier les identifiants de la base de données (DB_HOST, DB_PASSWORD, etc.) à ton application Laravel.

### 4. Configurer les variables manquantes (Google OAuth)
Pendant ou après le déploiement, Render te demandera de remplir les variables qui ont `sync: false` dans le `render.yaml`.
Va dans les **Environment Variables** de ton Web Service sur le dashboard Render et ajoute :
- `GOOGLE_CLIENT_ID` : Ton ID Google.
- `GOOGLE_CLIENT_SECRET` : Ton secret Google.
- `GOOGLE_REDIRECT_URI` : `https://ton-app-render.onrender.com/auth/google/callback`

### 5. Autoriser l'URL sur Google Cloud
⚠️ **Très important !**
N'oublie pas d'aller sur [Google Cloud Console](https://console.cloud.google.com/apis/credentials).
Dans les paramètres de ton client OAuth, ajoute la nouvelle URL de retour générée par Render (ex: `https://ton-app-render.onrender.com/auth/google/callback`) dans les **URI de redirection autorisés**.

## Pourquoi PostgreSQL et pas SQLite sur Render ?
Sur Render (comme sur Heroku), le système de fichiers (où le conteneur tourne) est **éphémère**.
Chaque fois que Render redémarre ton application ou fait un déploiement, le disque est réinitialisé.
Si tu avais gardé la base `database.sqlite`, **tous les utilisateurs seraient effacés tous les jours !**
Avec PostgreSQL (hébergé séparément), tes données sont saines et sauves.
