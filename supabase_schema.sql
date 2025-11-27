-- Enable the UUID extension
create extension if not exists "uuid-ossp";

-- Create Tenants Table
create table public.tenants (
  id uuid default gen_random_uuid() primary key,
  name text not null,
  slug text not null unique,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Create Profiles Table (extends Supabase Auth)
create table public.profiles (
  id uuid references auth.users on delete cascade primary key,
  tenant_id uuid references public.tenants(id),
  name text,
  email text,
  referral_code text unique,
  parent_id uuid references public.profiles(id),
  path text, -- Materialized path (e.g., "grandparent_uuid/parent_uuid/my_uuid")
  is_boss boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable Row Level Security (RLS)
alter table public.tenants enable row level security;
alter table public.profiles enable row level security;

-- RLS Policies

-- Tenants: Everyone can read tenants (for registration dropdowns), but only authenticated users can create them (via our app logic, strictly speaking, we might want to lock this down more in prod, but for MVP this is fine).
create policy "Enable read access for all users" on public.tenants for select using (true);
create policy "Enable insert for authenticated users" on public.tenants for insert with check (true);

-- Profiles: 
-- 1. Public can read basic profile info (needed for referral code lookup during registration)
create policy "Public can read profiles for referral" on public.profiles for select using (true);

-- 2. Users can insert their own profile (triggered by client-side registration for this MVP)
create policy "Users can insert their own profile" on public.profiles for insert with check (auth.uid() = id);

-- 3. Users can update their own profile
create policy "Users can update own profile" on public.profiles for update using (auth.uid() = id);

-- Storage (Simulated Hierarchy Helpers)
-- You might want database functions for getting tree structures in the future, 
-- but for this frontend-only MVP, we will handle tree building in JavaScript.
