-- Minimal follow-up: preserve the tested access model while removing duplicate
-- SELECT policies, evaluating auth.uid once per statement, and indexing FKs.
create index if not exists link_codes_elder on care_private.link_codes(elder_id);
create index if not exists care_schedules_medication on public.care_schedules(medication_id);
create index if not exists care_doses_medication on public.care_doses(medication_id);

drop policy if exists profiles_read_linked on public.profiles;
drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_select_visible on public.profiles;
create policy profiles_select_visible on public.profiles for select to authenticated
 using(id=(select auth.uid()) or care_private.linked_profile(id));

drop policy if exists care_link_read on public.care_links;
create policy care_link_read on public.care_links for select to authenticated
 using(elder_id=(select auth.uid()) or caregiver_id=(select auth.uid()));

do $$ declare t text; predicate text; begin
 foreach t in array array['care_readings','care_contacts','care_medical_cards','care_zones','care_locations'] loop
  execute format('drop policy if exists care_write on public.%I',t);
  execute format('drop policy if exists care_insert on public.%I',t);
  execute format('drop policy if exists care_update on public.%I',t);
  execute format('drop policy if exists care_delete on public.%I',t);
  if t='care_zones' then
   predicate='care_private.can_read_elder(elder_id)';
  else
   predicate='elder_id=(select auth.uid()) and care_private.has_role(''elder'')';
  end if;
  execute format('create policy care_insert on public.%I for insert to authenticated with check(%s)',t,predicate);
  execute format('create policy care_update on public.%I for update to authenticated using(%s) with check(%s)',t,predicate,predicate);
  execute format('create policy care_delete on public.%I for delete to authenticated using(%s)',t,predicate);
 end loop;
end $$;
