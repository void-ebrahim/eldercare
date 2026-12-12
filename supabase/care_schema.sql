-- Additive migration. Existing accounts and profiles are preserved.
create schema if not exists care_private;
revoke all on schema care_private from public, anon;
grant usage on schema care_private to authenticated;
alter table public.profiles add column if not exists phone text not null default '';
do $$ begin
 if not exists(select 1 from pg_constraint where conrelid='public.profiles'::regclass and conname='profiles_phone_length') then
 alter table public.profiles add constraint profiles_phone_length check(char_length(phone)<=40);
 end if;
end $$;
grant update (phone) on public.profiles to authenticated;
-- Remove legacy table/column grants that could allow changing a role after
-- it has been selected. Users may continue editing their own contact details.
revoke update on public.profiles from authenticated;
grant update (full_name, phone) on public.profiles to authenticated;

create table if not exists public.care_links (
 id uuid primary key default gen_random_uuid(),
 elder_id uuid not null references public.profiles(id),
 caregiver_id uuid not null references public.profiles(id),
 relationship text not null default '' check(char_length(relationship)<=80),
 created_at timestamptz not null default now(), revoked_at timestamptz,
 check(elder_id<>caregiver_id)
);
create unique index if not exists care_links_active_pair on public.care_links(elder_id,caregiver_id) where revoked_at is null;
create index if not exists care_links_caregiver on public.care_links(caregiver_id) where revoked_at is null;

create table if not exists care_private.link_codes (
 code_hash text primary key, elder_id uuid not null references public.profiles(id),
 expires_at timestamptz not null, used_at timestamptz
);
create table if not exists care_private.link_attempts (
 user_id uuid not null, minute timestamptz not null, attempts integer not null,
 primary key(user_id,minute)
);
create index if not exists link_codes_elder on care_private.link_codes(elder_id);
revoke all on all tables in schema care_private from public,anon,authenticated;

create or replace function care_private.has_role(wanted text) returns boolean
 language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and exists(select 1 from public.profiles where id=auth.uid() and role=wanted)
$$;
create or replace function care_private.can_read_elder(target uuid) returns boolean
 language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and (target=auth.uid() or exists(
 select 1 from public.care_links l where l.elder_id=target and l.caregiver_id=auth.uid() and l.revoked_at is null))
$$;
create or replace function care_private.linked_profile(target uuid) returns boolean
 language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and exists(select 1 from public.care_links l where l.revoked_at is null
 and ((l.elder_id=auth.uid() and l.caregiver_id=target) or (l.caregiver_id=auth.uid() and l.elder_id=target)))
$$;
revoke all on function care_private.has_role(text),care_private.can_read_elder(uuid),care_private.linked_profile(uuid) from public,anon;
grant execute on function care_private.has_role(text),care_private.can_read_elder(uuid),care_private.linked_profile(uuid) to authenticated;
drop policy if exists profiles_read_linked on public.profiles;
drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_select_visible on public.profiles;
create policy profiles_select_visible on public.profiles for select to authenticated
 using(id=(select auth.uid()) or care_private.linked_profile(id));

create table if not exists public.care_medications (
 id uuid primary key default gen_random_uuid(), elder_id uuid not null references public.profiles(id),
 name text not null check(char_length(trim(name)) between 1 and 120),
 dosage text not null check(char_length(trim(dosage)) between 1 and 120),
 instructions text not null default '' check(char_length(instructions)<=1000),
 archived boolean not null default false, created_at timestamptz not null default now(),
 start_date date not null default ((now() at time zone 'Africa/Cairo')::date), end_date date,
 check(end_date is null or end_date>=start_date)
);
create table if not exists public.care_schedules (
 id uuid primary key default gen_random_uuid(), medication_id uuid not null references public.care_medications(id),
 elder_id uuid not null references public.profiles(id), time text not null check(time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
 weekdays integer[] not null check(cardinality(weekdays)>0 and weekdays <@ array[1,2,3,4,5,6,7]),
 archived boolean not null default false
);
-- These columns are additive when rerunning an earlier care migration.
alter table public.care_medications add column if not exists start_date date not null default ((now() at time zone 'Africa/Cairo')::date);
alter table public.care_medications add column if not exists end_date date;
do $$ begin
 if not exists(select 1 from pg_constraint where conrelid='public.care_medications'::regclass and conname='care_medications_date_order') then
 alter table public.care_medications add constraint care_medications_date_order check(end_date is null or end_date>=start_date);
 end if;
end $$;
create table if not exists public.care_doses (
 id uuid primary key default gen_random_uuid(), schedule_id uuid not null references public.care_schedules(id),
 medication_id uuid not null references public.care_medications(id), elder_id uuid not null references public.profiles(id),
 day date not null, status text not null check(status in ('taken','missed')),
 recorded_at timestamptz not null default now(), unique(schedule_id,day)
);
create index if not exists care_schedules_medication on public.care_schedules(medication_id);
create index if not exists care_doses_medication on public.care_doses(medication_id);
create table if not exists public.care_readings (
 id uuid primary key default gen_random_uuid(), elder_id uuid not null references public.profiles(id),
 type text not null check(type in ('bloodPressure','heartRate','bloodSugar','weight','steps','sleep')),
 value double precision not null check(value>=0 and value<'Infinity'::double precision),
 secondary_value double precision check(secondary_value>=0 and secondary_value<'Infinity'::double precision),
 unit text not null check(char_length(unit) between 1 and 30),
 measured_at timestamptz not null, notes text not null default '' check(char_length(notes)<=1000)
);
create table if not exists public.care_contacts (
 id uuid primary key default gen_random_uuid(), elder_id uuid not null references public.profiles(id),
 name text not null check(char_length(trim(name)) between 1 and 120),
 phone text not null check(char_length(trim(phone)) between 3 and 40),
 relationship text not null default '' check(char_length(relationship)<=80), priority integer not null default 0
);
create table if not exists public.care_medical_cards (
 elder_id uuid primary key references public.profiles(id), blood_type text not null default '',
 conditions text not null default '' check(char_length(conditions)<=3000),
 allergies text not null default '' check(char_length(allergies)<=3000),
 notes text not null default '' check(char_length(notes)<=3000)
);
create table if not exists public.care_zones (
 id uuid primary key default gen_random_uuid(), elder_id uuid not null references public.profiles(id),
 name text not null check(char_length(trim(name)) between 1 and 120),
 latitude double precision not null check(latitude between -90 and 90),
 longitude double precision not null check(longitude between -180 and 180),
 radius_meters double precision not null check(radius_meters between 25 and 100000), enabled boolean not null default true
);
create table if not exists public.care_locations (
 elder_id uuid primary key references public.profiles(id),
 latitude double precision not null check(latitude between -90 and 90),
 longitude double precision not null check(longitude between -180 and 180),
 accuracy double precision check(accuracy>=0 and accuracy<100000), captured_at timestamptz not null
);
create table if not exists public.care_alerts (
 id uuid primary key default gen_random_uuid(), elder_id uuid not null references public.profiles(id),
 kind text not null check(kind in ('sos','fall','safeZoneExit','medicationMissed')),
 message text not null default '' check(char_length(message)<=1000),
 created_at timestamptz not null default now(), resolved_at timestamptz,
 latitude double precision check(latitude between -90 and 90), longitude double precision check(longitude between -180 and 180)
);

-- A foreground GPS update may create an exit alert; no synthetic movement is stored.
create or replace function care_private.location_zone_alert() returns trigger
 language plpgsql security definer set search_path='' as $$
 declare z public.care_zones; distance_m double precision; has_zone boolean=false; begin
 for z in select * from public.care_zones where elder_id=new.elder_id and enabled loop
 has_zone=true;
 distance_m=6371000*2*asin(sqrt(least(1.0,
   power(sin(radians(new.latitude-z.latitude)/2),2)+
   cos(radians(z.latitude))*cos(radians(new.latitude))*power(sin(radians(new.longitude-z.longitude)/2),2))));
 -- Enabled safe zones form a union: being inside any one of them is safe.
 if distance_m<=z.radius_meters+coalesce(new.accuracy,0) then return new; end if;
 end loop;
 if has_zone and not exists(
   select 1 from public.care_alerts where elder_id=new.elder_id and kind='safeZoneExit' and resolved_at is null
 ) then
 insert into public.care_alerts(elder_id,kind,message,latitude,longitude)
 values(new.elder_id,'safeZoneExit','Latest shared location is outside all enabled safe zones.',new.latitude,new.longitude);
 end if;
 return new;
 end $$;
revoke all on function care_private.location_zone_alert() from public,anon,authenticated;
drop trigger if exists care_location_zone_alert on public.care_locations;
create trigger care_location_zone_alert after insert or update on public.care_locations
 for each row execute function care_private.location_zone_alert();

do $$ declare t text; begin
 foreach t in array array['care_links','care_medications','care_schedules','care_doses','care_readings','care_contacts','care_medical_cards','care_zones','care_locations','care_alerts'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from public, anon, authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
 if t<>'care_links' then
 execute format('drop policy if exists care_read on public.%I',t);
 execute format('create policy care_read on public.%I for select to authenticated using(care_private.can_read_elder(elder_id))',t);
 execute format('create index if not exists %I on public.%I(elder_id)',t||'_elder',t);
 end if;
 end loop;
end $$;
drop policy if exists care_link_read on public.care_links;
create policy care_link_read on public.care_links for select to authenticated
 using(elder_id=(select auth.uid()) or caregiver_id=(select auth.uid()));

-- Only the elder can change their medical records. A linked caregiver may edit safe zones.
do $$ declare t text; predicate text; begin
 foreach t in array array['care_readings','care_contacts','care_medical_cards','care_zones','care_locations'] loop
 execute format('grant insert, update, delete on public.%I to authenticated',t);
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

create or replace function care_private.link_attempt() returns boolean
 language plpgsql security definer set search_path='' as $$
 declare n integer; begin
 insert into care_private.link_attempts(user_id,minute,attempts) values(auth.uid(),date_trunc('minute',clock_timestamp()),1)
 on conflict(user_id,minute) do update set attempts=care_private.link_attempts.attempts+1 returning attempts into n;
 return n<=10;
 end $$;
revoke all on function care_private.link_attempt() from public,anon,authenticated;

create or replace function public.care_issue_link_code() returns jsonb
 language plpgsql security definer set search_path='' as $$
 declare raw text; expiry timestamptz; begin
 if not care_private.has_role('elder') then raise insufficient_privilege using message='Elder account required'; end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text,0));
 update care_private.link_codes set used_at=now() where elder_id=auth.uid() and used_at is null;
 raw=upper(encode(extensions.gen_random_bytes(9),'hex')); expiry=now()+interval '15 minutes';
 insert into care_private.link_codes(code_hash,elder_id,expires_at) values(encode(extensions.digest(raw,'sha256'),'hex'),auth.uid(),expiry);
 return jsonb_build_object('code',raw,'expires_at',expiry);
 end $$;

create or replace function public.care_preview_link(code text) returns jsonb
 language plpgsql security definer set search_path='' as $$
 declare target uuid; pname text; begin
 if not care_private.has_role('caregiver') then raise insufficient_privilege using message='Caregiver account required'; end if;
 if not care_private.link_attempt() then return jsonb_build_object('error','rate_limited'); end if;
 select c.elder_id into target from care_private.link_codes c where c.code_hash=encode(extensions.digest(upper(trim(code)),'sha256'),'hex') and c.used_at is null and c.expires_at>now();
 if target is null then return jsonb_build_object('error','invalid_code'); end if;
 select full_name into pname from public.profiles where id=target and role='elder';
 if pname is null then return jsonb_build_object('error','invalid_code'); end if;
 return jsonb_build_object('id',target,'full_name',pname,'role','elder');
 end $$;

create or replace function public.care_redeem_link(code text, relationship text default '') returns jsonb
 language plpgsql security definer set search_path='' as $$
 declare c care_private.link_codes; lid uuid; begin
 if not care_private.has_role('caregiver') then raise insufficient_privilege using message='Caregiver account required'; end if;
 if char_length(relationship)>80 then raise check_violation using message='Relationship is too long'; end if;
 if not care_private.link_attempt() then return jsonb_build_object('error','rate_limited'); end if;
 select * into c from care_private.link_codes where code_hash=encode(extensions.digest(upper(trim(code)),'sha256'),'hex') for update;
 if c.elder_id is null or c.used_at is not null or c.expires_at<=now() then return jsonb_build_object('error','invalid_code'); end if;
 if not exists(select 1 from public.profiles where id=c.elder_id and role='elder') then return jsonb_build_object('error','invalid_code'); end if;
 if exists(select 1 from public.care_links where elder_id=c.elder_id and caregiver_id=auth.uid() and revoked_at is null) then return jsonb_build_object('error','already_linked'); end if;
 insert into public.care_links(elder_id,caregiver_id,relationship) values(c.elder_id,auth.uid(),relationship) returning id into lid;
 update care_private.link_codes set used_at=now() where code_hash=c.code_hash;
 return jsonb_build_object('id',lid);
 end $$;

create or replace function public.care_revoke_link(link_id uuid) returns void
 language plpgsql security definer set search_path='' as $$
 begin
 update public.care_links set revoked_at=now() where id=link_id and (elder_id=auth.uid() or caregiver_id=auth.uid()) and revoked_at is null;
 if not found then raise insufficient_privilege using message='Active link not found'; end if;
 end $$;

create or replace function public.care_save_medication(medication jsonb) returns uuid
 language plpgsql security definer set search_path='' as $$
 declare mid uuid; sid uuid; item jsonb; kept uuid[]='{}'; begin
 if not care_private.has_role('elder') then raise insufficient_privilege using message='Elder account required'; end if;
 if jsonb_typeof(medication) is distinct from 'object' or jsonb_typeof(medication->'schedules') is distinct from 'array' then
 raise check_violation using message='Medication schedules must be an array'; end if;
 if jsonb_array_length(medication->'schedules') not between 1 and 24 then raise check_violation using message='Use 1 to 24 daily schedules'; end if;
 for item in select * from jsonb_array_elements(medication->'schedules') loop
 if jsonb_typeof(item) is distinct from 'object' or jsonb_typeof(item->'weekdays') is distinct from 'array'
 or coalesce(item->>'time','') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
 raise check_violation using message='Use a valid time and weekdays'; end if;
 if jsonb_array_length(item->'weekdays') not between 1 and 7 then raise check_violation using message='Use 1 to 7 weekdays'; end if;
 if exists(select 1 from jsonb_array_elements(item->'weekdays') d(value) where jsonb_typeof(d.value)<>'number' or d.value::text !~ '^[1-7]$')
 or (select count(*)<>count(distinct value) from jsonb_array_elements(item->'weekdays')) then
 raise check_violation using message='Weekdays must be unique numbers from 1 to 7'; end if;
 end loop;
 if exists(select 1 from jsonb_array_elements(medication->'schedules') a(item) where nullif(a.item->>'id','') is not null group by a.item->>'id' having count(*)>1) then
 raise check_violation using message='Do not repeat a schedule identity'; end if;
 if exists(select 1 from jsonb_array_elements(medication->'schedules') with ordinality a(item,position)
 join jsonb_array_elements(medication->'schedules') with ordinality b(item,position) on a.position<b.position
 where a.item->>'time'=b.item->>'time' and exists(
 select 1 from jsonb_array_elements_text(a.item->'weekdays') ad(day)
 join jsonb_array_elements_text(b.item->'weekdays') bd(day) using(day))) then
 raise check_violation using message='Do not repeat a medication time on the same weekday'; end if;
 mid=nullif(medication->>'id','')::uuid;
 if mid is null then
 insert into public.care_medications(elder_id,name,dosage,instructions,start_date,end_date) values(auth.uid(),trim(medication->>'name'),trim(medication->>'dosage'),coalesce(medication->>'instructions',''),coalesce(nullif(medication->>'start_date','')::date,(now() at time zone 'Africa/Cairo')::date),nullif(medication->>'end_date','')::date) returning id into mid;
 else
 update public.care_medications set name=trim(medication->>'name'),dosage=trim(medication->>'dosage'),instructions=coalesce(medication->>'instructions',''),start_date=coalesce(nullif(medication->>'start_date','')::date,start_date),end_date=nullif(medication->>'end_date','')::date where id=mid and elder_id=auth.uid() and not archived;
 if not found then raise insufficient_privilege using message='Medication not found'; end if;
 end if;
 for item in select * from jsonb_array_elements(medication->'schedules') loop
 sid=nullif(item->>'id','')::uuid;
 if sid is null then
 insert into public.care_schedules(medication_id,elder_id,time,weekdays) values(mid,auth.uid(),item->>'time',array(select jsonb_array_elements_text(item->'weekdays')::int)) returning id into sid;
 else
 update public.care_schedules set time=item->>'time',weekdays=array(select jsonb_array_elements_text(item->'weekdays')::int),archived=false where id=sid and medication_id=mid and elder_id=auth.uid();
 if not found then raise insufficient_privilege using message='Schedule not found'; end if;
 end if;
 kept=array_append(kept,sid);
 end loop;
 update public.care_schedules set archived=true where medication_id=mid and not(id=any(kept));
 return mid;
 end $$;
create or replace function public.care_archive_medication(medication_id uuid) returns void
 language plpgsql security definer set search_path='' as $$ begin
 if not care_private.has_role('elder') then raise insufficient_privilege; end if;
 update public.care_medications set archived=true where id=medication_id and elder_id=auth.uid();
 if not found then raise insufficient_privilege using message='Medication not found'; end if;
 update public.care_schedules set archived=true where care_schedules.medication_id=care_archive_medication.medication_id and elder_id=auth.uid();
 end $$;
create or replace function public.care_record_dose(schedule_id uuid, dose_day date, dose_status text) returns void
 language plpgsql security definer set search_path='' as $$ declare s public.care_schedules; begin
 if not care_private.has_role('elder') then raise insufficient_privilege; end if;
 select * into s from public.care_schedules where id=schedule_id and elder_id=auth.uid() and not archived;
 if s.id is null then raise insufficient_privilege using message='Schedule not found'; end if;
 if dose_day>(now() at time zone 'Africa/Cairo')::date or not(extract(isodow from dose_day)::int=any(s.weekdays)) or not exists(select 1 from public.care_medications m where m.id=s.medication_id and m.start_date<=dose_day and (m.end_date is null or m.end_date>=dose_day) and not m.archived) then raise check_violation using message='Invalid dose day'; end if;
 insert into public.care_doses(schedule_id,medication_id,elder_id,day,status) values(s.id,s.medication_id,auth.uid(),dose_day,dose_status)
 on conflict on constraint care_doses_schedule_id_day_key do update set status=excluded.status,recorded_at=now();
 end $$;
create or replace function public.care_send_sos(message text default '', latitude double precision default null, longitude double precision default null) returns uuid
 language plpgsql security definer set search_path='' as $$ declare aid uuid; begin
 if not care_private.has_role('elder') then raise insufficient_privilege; end if;
 insert into public.care_alerts(elder_id,kind,message,latitude,longitude) values(auth.uid(),'sos',message,latitude,longitude) returning id into aid; return aid;
 end $$;
create or replace function public.care_resolve_alert(alert_id uuid) returns void
 language plpgsql security definer set search_path='' as $$ declare target uuid; begin
 select elder_id into target from public.care_alerts where id=alert_id;
 if target is null or not care_private.can_read_elder(target) then raise insufficient_privilege; end if;
 update public.care_alerts set resolved_at=now() where id=alert_id and resolved_at is null;
 end $$;

revoke all on function public.care_issue_link_code(),public.care_preview_link(text),public.care_redeem_link(text,text),public.care_revoke_link(uuid),public.care_save_medication(jsonb),public.care_archive_medication(uuid),public.care_record_dose(uuid,date,text),public.care_send_sos(text,double precision,double precision),public.care_resolve_alert(uuid) from public,anon;
grant execute on function public.care_issue_link_code(),public.care_preview_link(text),public.care_redeem_link(text,text),public.care_revoke_link(uuid),public.care_save_medication(jsonb),public.care_archive_medication(uuid),public.care_record_dose(uuid,date,text),public.care_send_sos(text,double precision,double precision),public.care_resolve_alert(uuid) to authenticated;
