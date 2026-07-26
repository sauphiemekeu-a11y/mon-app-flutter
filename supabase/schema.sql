-- ============================================================
-- SCHEMA SUPABASE — SuperMarché App
-- À exécuter dans : Dashboard Supabase > SQL Editor > New query
-- ============================================================

-- ---------- TABLE PROFILES (infos utilisateur + rôle) ----------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  role text not null default 'client' check (role in ('admin', 'employe', 'livreur', 'client')),
  phone text,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Tout utilisateur connecté peut lire tous les profils (nécessaire pour l'écran admin
-- "Utilisateurs & rôles" et pour afficher les noms de livreurs/clients dans les commandes)
create policy "profiles_select_authenticated"
  on public.profiles for select
  using (auth.role() = 'authenticated');

-- Un utilisateur ne peut créer que SON PROPRE profil (à l'inscription)
create policy "profiles_insert_own"
  on public.profiles for insert
  with check (auth.uid() = id);

-- Un utilisateur peut modifier son propre profil ; un admin peut modifier n'importe lequel
create policy "profiles_update_own_or_admin"
  on public.profiles for update
  using (
    auth.uid() = id
    or exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin')
  );

-- ---------- TABLE PRODUCTS (stock) ----------
create table public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'Divers',
  price numeric not null default 0,
  stock_quantity integer not null default 0,
  low_stock_threshold integer not null default 10,
  image_url text,
  barcode text,
  updated_at timestamptz not null default now()
);

alter table public.products enable row level security;

-- Tout le monde connecté peut voir les produits (catalogue client inclus)
create policy "products_select_authenticated"
  on public.products for select
  using (auth.role() = 'authenticated');

-- Seuls admin/employe peuvent créer/modifier/supprimer des produits
create policy "products_write_admin_employe"
  on public.products for all
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'employe')
    )
  )
  with check (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'employe')
    )
  );

-- ---------- TABLE ORDERS (commandes) ----------
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles (id),
  client_name text not null,
  items jsonb not null default '[]'::jsonb,
  status text not null default 'enAttente'
    check (status in ('enAttente','confirmee','enPreparation','enLivraison','livree','annulee')),
  livreur_id uuid references public.profiles (id),
  delivery_address text not null,
  created_at timestamptz not null default now()
);

alter table public.orders enable row level security;

-- Un client voit ses propres commandes ; livreur/admin/employe voient tout
create policy "orders_select"
  on public.orders for select
  using (
    client_id = auth.uid()
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'employe', 'livreur')
    )
  );

-- Un client authentifié peut créer une commande pour lui-même
create policy "orders_insert_own"
  on public.orders for insert
  with check (client_id = auth.uid());

-- admin/employe/livreur peuvent modifier une commande (statut, assignation livreur)
create policy "orders_update_staff"
  on public.orders for update
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'employe', 'livreur')
    )
  );

-- ---------- FONCTION : ajustement atomique du stock ----------
-- Évite les problèmes de concurrence (ex: deux commandes simultanées sur le même produit)
create or replace function public.adjust_stock(p_product_id uuid, p_delta integer)
returns void
language plpgsql
security definer
as $$
begin
  update public.products
  set stock_quantity = greatest(0, stock_quantity + p_delta),
      updated_at = now()
  where id = p_product_id;
end;
$$;

-- ---------- REALTIME (pour les StreamBuilder de l'app) ----------
alter publication supabase_realtime add table public.products;
alter publication supabase_realtime add table public.orders;
alter publication supabase_realtime add table public.profiles;
