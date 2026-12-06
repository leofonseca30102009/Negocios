-- Prévias de site geradas na aba Biblioteca do Negócios.
-- Rodar uma vez no SQL Editor do Supabase (projeto lpnzcxxxywaknghxcpah).
--
-- Quem é membro do projeto lê e grava as prévias do projeto.
-- O público (cliente abrindo o link) NÃO lê a tabela: só chama previa_por_slug(código),
-- que devolve uma prévia por vez. Assim ninguém lista as prévias nem vê dados do CRM.

create table if not exists public.previas (
  slug           text primary key check (slug ~ '^[a-z0-9-]{6,60}$'),
  projeto_id     uuid not null references public.neg_projetos(id) on delete cascade,
  lead_id        text check (lead_id is null or char_length(lead_id) <= 80),
  template       text not null check (template ~ '^[a-z0-9-]{1,40}$'),
  dados          jsonb not null default '{}'::jsonb check (pg_column_size(dados) <= 65536),
  vendedor_whats text check (vendedor_whats is null or char_length(vendedor_whats) <= 30),
  criado_por     uuid not null default auth.uid() references auth.users(id),
  criado_em      timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

alter table public.previas enable row level security;

create policy previas_ler on public.previas for select to authenticated
  using (exists (select 1 from public.neg_membros m where m.projeto_id = previas.projeto_id and m.user_id = auth.uid()));
create policy previas_criar on public.previas for insert to authenticated
  with check (exists (select 1 from public.neg_membros m where m.projeto_id = previas.projeto_id and m.user_id = auth.uid()));
create policy previas_mudar on public.previas for update to authenticated
  using (exists (select 1 from public.neg_membros m where m.projeto_id = previas.projeto_id and m.user_id = auth.uid()))
  with check (exists (select 1 from public.neg_membros m where m.projeto_id = previas.projeto_id and m.user_id = auth.uid()));
create policy previas_apagar on public.previas for delete to authenticated
  using (exists (select 1 from public.neg_membros m where m.projeto_id = previas.projeto_id and m.user_id = auth.uid()));

-- leitura pública de UMA prévia pelo código do link
create or replace function public.previa_por_slug(s text)
returns table (template text, dados jsonb, vendedor_whats text)
language sql stable security definer set search_path = ''
as $$
  select p.template, p.dados, p.vendedor_whats from public.previas p where p.slug = s;
$$;
revoke all on function public.previa_por_slug(text) from public;
grant execute on function public.previa_por_slug(text) to anon, authenticated;

create or replace function public.previas_touch() returns trigger
language plpgsql set search_path = ''
as $$ begin new.updated_at = now(); return new; end $$;
create trigger previas_touch before update on public.previas
  for each row execute function public.previas_touch();
