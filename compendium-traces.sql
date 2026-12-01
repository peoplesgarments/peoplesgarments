-- TRACES: lets the public page read visitors' notes anonymously (no ids, no secrets).
-- Run once in Supabase → SQL Editor. If your visits table is not called
-- compendium_visits, or its JSON column is not called data, change those two names below
-- (they are in compendium-setup.sql, the file that made the table).

create or replace function public.get_compendium_traces()
returns table (w text, doc text, quote text, comment text, a text, at text)
language sql
security definer
set search_path = public
as $$
  -- notes and highlights left in any window: data->'readerNotes' = { windowKey: [ {quote, comment, at}, ... ] }
  select n.key as w, null::text as doc,
         x->>'quote' as quote, x->>'comment' as comment, null::text as a, x->>'at' as at
  from compendium_visits v,
       jsonb_each(coalesce(v.data->'readerNotes','{}'::jsonb)) n,
       jsonb_array_elements(case when jsonb_typeof(n.value)='array' then n.value else '[]'::jsonb end) x
  union all
  -- words added under Lulah's notes and essays: data->'folders'->*->'replies' = { "docId/noteId": {a, at, ...} }
  select null::text as w, split_part(r.key,'/',1) as doc,
         null::text as quote, null::text as comment, r.value->>'a' as a, r.value->>'at' as at
  from compendium_visits v,
       jsonb_each(coalesce(v.data->'folders','{}'::jsonb)) f,
       jsonb_each(coalesce(f.value->'replies','{}'::jsonb)) r
  where jsonb_typeof(r.value)='object' and coalesce(r.value->>'a','')<>''
$$;

grant execute on function public.get_compendium_traces() to anon;
