-- M-01: Enforce non-overlapping financial periods per user (PostgreSQL 15)
-- Uses btree_gist in the extensions schema to avoid extension_in_public lint warnings.

create schema if not exists extensions;
create extension if not exists btree_gist with schema extensions;

set local search_path = public, extensions;

alter table public.financial_periods
  add constraint financial_periods_no_overlap
  exclude using gist (
    user_id with =,
    daterange(start_date, end_date, '[]') with &&
  );
