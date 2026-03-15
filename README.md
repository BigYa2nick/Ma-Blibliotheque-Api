# MaBibliothèque — API Backend

API REST pour l'application MaBibliothèque, construite avec Node.js et Express.

## Stack technique

- **Runtime** : Node.js
- **Framework** : Express.js
- **Base de données** : MySQL 8.0+
- **Auth** : JWT + bcrypt
- **Upload** : Multer
- **Variables d'environnement** : dotenv

## Fonctionnalités

- Authentification JWT (register, login)
- CRUD complet livres et mangas
- Gestion des emprunts et retours (livres + tomes)
- Upload d'images de couverture
- Gestion des rôles (user / admin)
- Score de fidélité automatique via triggers MySQL
- Vérification disponibilité exemplaires

## Prérequis

- Node.js 18+
- MySQL 8.0+
- WAMP / XAMPP ou serveur MySQL

## Installation

```bash
# Cloner le repo
git clone https://github.com/BigYa2nick/ma-bibliotheque-api.git
cd ma-bibliotheque-api

# Installer les dépendances
npm install

# Créer le fichier .env
cp .env.example .env
# Remplir les variables dans .env

# Importer la base de données
# Importer le fichier bibliotheque_app.sql dans phpMyAdmin

# Lancer le serveur
node server.js
```

## Configuration `.env`

```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=
DB_NAME=bibliotheque
JWT_SECRET=mabiblio_secret_key_2026
PORT=3000
```

## Structure du projet

```
biblio-api/
├── routes/
│   ├── auth.js        # Register + Login
│   ├── livres.js      # CRUD livres
│   ├── mangas.js      # CRUD mangas + tomes
│   ├── emprunts.js    # Emprunts livres + tomes
│   ├── users.js       # Gestion utilisateurs
│   └── upload.js      # Upload images
├── uploads/           # Images uploadées (ignoré par git)
├── db.js              # Connexion MySQL pool
├── server.js          # Point d'entrée
|── bibliotheque.sql   # Sql de la biblio
└── .env               # Variables d'environnement (ignoré par git)
```

## Endpoints API

### Auth
| Méthode | Route | Description |
|---------|-------|-------------|
| POST | `/api/auth/register` | Créer un compte |
| POST | `/api/auth/login` | Se connecter |

### Livres
| Méthode | Route | Accès | Description |
|---------|-------|-------|-------------|
| GET | `/api/livres` | Public | Liste des livres |
| GET | `/api/livres/:id` | Public | Détail d'un livre |
| POST | `/api/livres` | Admin | Ajouter un livre |
| PUT | `/api/livres/:id` | Admin | Modifier un livre |
| DELETE | `/api/livres/:id` | Admin | Supprimer un livre |

### Mangas
| Méthode | Route | Accès | Description |
|---------|-------|-------|-------------|
| GET | `/api/mangas` | Public | Liste des mangas |
| GET | `/api/mangas/:id/tomes` | Connecté | Tomes d'un manga |
| POST | `/api/mangas` | Admin | Ajouter un manga |
| POST | `/api/mangas/:id/tomes` | Admin | Ajouter un tome |
| PUT | `/api/mangas/:id` | Admin | Modifier un manga |
| DELETE | `/api/mangas/:id` | Admin | Supprimer un manga |

### Emprunts
| Méthode | Route | Accès | Description |
|---------|-------|-------|-------------|
| GET | `/api/emprunts/mes-emprunts` | Connecté | Mes livres empruntés |
| GET | `/api/emprunts/mes-tomes` | Connecté | Mes tomes empruntés |
| POST | `/api/emprunts/emprunter` | Connecté | Emprunter un livre |
| POST | `/api/mangas/emprunter` | Connecté | Emprunter un tome |
| PUT | `/api/emprunts/rendre/:id` | Connecté | Rendre un livre |
| PUT | `/api/mangas/rendre/:id` | Connecté | Rendre un tome |

### Upload
| Méthode | Route | Accès | Description |
|---------|-------|-------|-------------|
| POST | `/api/upload` | Connecté | Upload une image (max 2MB) |

## Base de données

La BD contient les tables suivantes :
- `INSCRIT` — utilisateurs avec rôles et score fidélité
- `LIVRE` — catalogue des livres
- `AUTEUR` — auteurs
- `TYPE_LIVRE` — genres
- `REDIGER` — relation auteur/livre
- `EDITION` — maisons d'édition
- `EXEMPLAIRE` — exemplaires physiques
- `EMPRUNT` — emprunts de livres
- `MANGA` — séries manga
- `TOME` — tomes des mangas
- `EMPRUNT_TOME` — emprunts de tomes

### Triggers MySQL
- `tg_verif_dispo` — bloque l'emprunt si exemplaire non disponible
- `tg_score_fidelite` — +1 point si rendu à temps, -2 si retard

## Comptes de test

| Email | Mot de passe | Rôle |
|-------|-------------|------|
| admin@biblio.com | password123 | Admin |
| alice@biblio.com | password123 | User |
| fatou@biblio.com | password123 | User |