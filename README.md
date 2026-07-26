# 🛒 SuperMarché — App de gestion de supermarché (Flutter + Supabase)

Même application que la version Firebase, mais avec **Supabase** comme backend
(base de données Postgres, authentification, temps réel).

Avantage pour toi : **pas de SDK C++ lourd à télécharger**, donc pas de galère
CMake/Visual Studio comme avec Firebase sur Windows. Supabase fonctionne en pur
Dart/HTTP, donc ça compile sans souci sur Windows, macOS, Linux, Web, Android, iOS.

## ✅ Fonctionnalités (identiques à la version Firebase)

- Authentification (connexion / inscription) avec Supabase Auth
- 4 rôles avec redirection automatique : **Admin**, **Employé**, **Livreur**, **Client**
- **Admin** : gestion du stock, gestion des utilisateurs/rôles, alerte stock faible
- **Employé** : consultation et ajustement du stock
- **Livreur** : commandes disponibles à prendre + suivi de ses courses
- **Client** : catalogue, panier, commande, historique
- Stock décrémenté automatiquement à chaque commande (fonction Postgres atomique)
- Mises à jour en temps réel via Supabase Realtime (équivalent des streams Firestore)

## 🚀 Mise en route

### 1. Installer les dépendances

```bash
flutter pub get
```

### 2. Créer un projet Supabase

1. Va sur [supabase.com](https://supabase.com) → **New project**
2. Choisis un nom, un mot de passe de base de données, une région proche de toi
3. Attends 1-2 minutes que le projet soit prêt

### 3. Créer les tables (schéma SQL)

1. Dans le dashboard Supabase → **SQL Editor** → **New query**
2. Copie-colle tout le contenu du fichier `supabase/schema.sql` (fourni dans ce projet)
3. Clique **Run**

Ça crée automatiquement :
- Les tables `profiles`, `products`, `orders`
- Les règles de sécurité (Row Level Security) selon les rôles
- La fonction `adjust_stock` pour des mises à jour de stock fiables
- L'activation du temps réel sur ces 3 tables

### 4. Récupérer tes clés API

1. Dashboard Supabase → **Project Settings** (icône engrenage) → **API**
2. Copie :
   - **Project URL** (ex: `https://xxxxx.supabase.co`)
   - **anon public** key (une longue chaîne de caractères)

### 5. Configurer l'app

Ouvre `lib/main.dart` et remplace ces deux lignes avec tes vraies valeurs :

```dart
const String supabaseUrl = 'https://TON_PROJET.supabase.co';
const String supabaseAnonKey = 'TA_CLE_ANON_PUBLIC';
```

### 6. Désactiver la confirmation par email (pour tester rapidement)

Par défaut, Supabase demande une confirmation par email à l'inscription.
Pour simplifier les tests en développement :

1. Dashboard Supabase → **Authentication** → **Providers** → **Email**
2. Désactive **"Confirm email"**

(Tu pourras la réactiver plus tard en production si tu veux plus de sécurité.)

### 7. Lancer l'app

```bash
flutter run
```

### 8. Créer ton premier compte Admin

1. Dans l'app, clique **"S'inscrire"** → crée ton compte (tu seras "client" par défaut)
2. Dashboard Supabase → **Table Editor** → table `profiles`
3. Trouve ta ligne (via ton email) → change la colonne `role` de `client` à `admin`
4. Retourne dans l'app, déconnecte-toi puis reconnecte-toi

Tu es maintenant admin ! Tu peux gérer le stock et promouvoir d'autres comptes
en `employe` ou `livreur` directement depuis l'écran "Utilisateurs & rôles" de l'app.

## 📁 Différences techniques vs la version Firebase

| Firebase | Supabase (cette version) |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | `supabase_flutter` (un seul package) |
| `FirestoreService` | `DatabaseService` |
| IDs en `camelCase` | Colonnes en `snake_case` (convention Postgres) |
| Firestore (NoSQL) | Postgres (SQL relationnel) |
| Règles de sécurité Firestore | Row Level Security (RLS) Postgres |
| `flutterfire configure` (génère des fichiers) | Juste 2 constantes à coller dans `main.dart` |

## 🔜 Pistes pour la suite

- Écran détaillé des commandes admin (liste + changement de statut)
- Notifications (Supabase Realtime + un package de notifications locales)
- Upload de photos produits (Supabase Storage, inclus dans ton projet gratuitement)
- Statistiques de ventes (fl_chart déjà inclus)
- Scan de code-barres pour le stock (mobile_scanner)
