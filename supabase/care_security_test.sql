-- Run as the project owner. Every test fixture is rolled back, including auth.users.
begin;
-- Privilege checks run as owner before exercising real RLS under authenticated/anon.
do $$ declare signature text; table_name text; begin
 foreach signature in array array[
 'public.care_issue_link_code()','public.care_preview_link(text)',
 'public.care_redeem_link(text,text)','public.care_revoke_link(uuid)',
 'public.care_save_medication(jsonb)','public.care_archive_medication(uuid)',
 'public.care_record_dose(uuid,date,text)','public.care_send_sos(text,double precision,double precision)',
 'public.care_resolve_alert(uuid)'] loop
 if has_function_privilege('anon',signature,'EXECUTE') then raise exception 'Anonymous RPC allowed: %',signature; end if;
 if not has_function_privilege('authenticated',signature,'EXECUTE') then raise exception 'Authenticated RPC missing: %',signature; end if;
 end loop;
 foreach table_name in array array['care_links','care_medications','care_schedules','care_doses','care_readings','care_contacts','care_medical_cards','care_zones','care_locations','care_alerts'] loop
 if not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname=table_name and c.relrowsecurity) then raise exception 'RLS disabled: %',table_name; end if;
 if has_table_privilege('anon','public.'||table_name,'SELECT') then raise exception 'Anonymous care table access: %',table_name; end if;
 end loop;
 foreach table_name in array array['care_links','care_medications','care_schedules','care_doses','care_alerts'] loop
 if has_table_privilege('authenticated','public.'||table_name,'INSERT,UPDATE,DELETE') then raise exception 'Direct protected write allowed: %',table_name; end if;
 end loop;
 if has_table_privilege('authenticated','care_private.link_codes','SELECT') then raise exception 'Private code hashes exposed'; end if;
 if has_function_privilege('authenticated','care_private.link_attempt()','EXECUTE') then raise exception 'Private throttling bypass exposed'; end if;
end $$;
set local role anon;
do $$ begin
 begin
 perform public.care_issue_link_code();
 raise exception 'Anonymous user executed care RPC';
 exception when insufficient_privilege then null; end;
end $$;
reset role;
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,
 raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('10000000-0000-4000-8000-000000000001','authenticated','authenticated','care-sql-elder1@example.invalid','',now(),'{}','{}',now(),now()),
 ('10000000-0000-4000-8000-000000000002','authenticated','authenticated','care-sql-elder2@example.invalid','',now(),'{}','{}',now(),now()),
 ('10000000-0000-4000-8000-000000000003','authenticated','authenticated','care-sql-caregiver@example.invalid','',now(),'{}','{}',now(),now());
insert into public.profiles(id,full_name,role) values
 ('10000000-0000-4000-8000-000000000001','SQL Elder One','elder'),
 ('10000000-0000-4000-8000-000000000002','SQL Elder Two','elder'),
 ('10000000-0000-4000-8000-000000000003','SQL Caregiver','caregiver');

set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
create temporary table care_test_values(name text primary key,value text);
insert into care_test_values values('code',(public.care_issue_link_code()->>'code'));
insert into care_test_values values('med',public.care_save_medication(jsonb_build_object(
 'name','SQL Medication','dosage','One tablet','schedules',jsonb_build_array(jsonb_build_object('time','08:00','weekdays',jsonb_build_array(1,2,3,4,5,6,7)))))::text);
insert into care_test_values values('schedule',(select id::text from public.care_schedules limit 1));
insert into public.care_contacts(elder_id,name,phone) values(auth.uid(),'Real Test Contact','12345');
-- Every malformed payload must roll back rather than create a schedule-free medication.
do $$ declare malformed jsonb; baseline integer; begin
 select count(*) into baseline from public.care_medications;
 for malformed in select value from jsonb_array_elements('[
 {"name":"Invalid","dosage":"One"},
 {"name":"Invalid","dosage":"One","schedules":null},
 {"name":"Invalid","dosage":"One","schedules":{}},
 {"name":"Invalid","dosage":"One","schedules":[]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"25:00","weekdays":[1]}]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"08:00","weekdays":null}]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"08:00","weekdays":[]}]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"08:00","weekdays":[0]}]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"08:00","weekdays":[1,1]}]},
 {"name":"Invalid","dosage":"One","schedules":[{"time":"08:00","weekdays":[1]},{"time":"08:00","weekdays":[1,2]}]}
 ]'::jsonb) loop
 begin
 perform public.care_save_medication(malformed);
 raise exception 'Malformed medication accepted: %',malformed;
 exception when check_violation then null; end;
 end loop;
 if(select count(*) from public.care_medications)<>baseline then raise exception 'Rejected medication left partial rows'; end if;
 begin
 perform public.care_save_medication(jsonb_build_object('id',(select value from care_test_values where name='med'),'name','Invalid','dosage','One','schedules',jsonb_build_array(
 jsonb_build_object('id',(select value from care_test_values where name='schedule'),'time','08:00','weekdays',jsonb_build_array(1)),
 jsonb_build_object('id',(select value from care_test_values where name='schedule'),'time','09:00','weekdays',jsonb_build_array(2)))));
 raise exception 'Repeated schedule identity accepted';
 exception when check_violation then null; end;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
do $$ begin
 if has_column_privilege('authenticated','public.profiles','role','UPDATE') then raise exception 'Direct profile role update allowed'; end if;
 begin
  update public.profiles set role='elder' where id=auth.uid();
  raise exception 'Direct role update succeeded';
 exception when insufficient_privilege then null; end;
 begin
  perform public.care_set_profile_role('elder');
  raise exception 'Existing profile role was changed';
 exception when check_violation then null; end;
 if exists(select 1 from public.profiles where id='10000000-0000-4000-8000-000000000001') then raise exception 'Unlinked profile leaked'; end if;
 if exists(select 1 from public.care_medications) then raise exception 'Unlinked medical data leaked'; end if;
 if(public.care_preview_link((select value from care_test_values where name='code'))->>'full_name')<>'SQL Elder One' then raise exception 'Valid link preview failed'; end if;
 if(public.care_preview_link((select value from care_test_values where name='code')) ? 'phone') then raise exception 'Preview leaked contact details'; end if;
 if exists(select 1 from public.profiles where id='10000000-0000-4000-8000-000000000001') then raise exception 'Preview granted access'; end if;
end $$;
insert into care_test_values values('link',public.care_redeem_link((select value from care_test_values where name='code'),'Family')->>'id');
do $$ begin
 if not exists(select 1 from public.care_medications where name='SQL Medication') then raise exception 'Linked data not readable'; end if;
 if(public.care_redeem_link((select value from care_test_values where name='code'),'Family')->>'error')<>'invalid_code' then raise exception 'Code reused'; end if;
 begin
 perform public.care_save_medication(jsonb_build_object('name','Forged','dosage','One','schedules','[]'::jsonb));
 raise exception 'Caregiver wrote medication';
 exception when insufficient_privilege then null; end;
 begin
 insert into public.care_contacts(elder_id,name,phone) values('10000000-0000-4000-8000-000000000001','Forged','123');
 raise exception 'Caregiver wrote contact';
 exception when insufficient_privilege then null; end;
end $$;
insert into public.care_zones(elder_id,name,latitude,longitude,radius_meters)
 values('10000000-0000-4000-8000-000000000001','Home',30,31,100);

select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
do $$ begin
 begin
 perform public.care_save_medication(jsonb_build_object('id',(select value from care_test_values where name='med'),'name','Forged','dosage','One','schedules',jsonb_build_array(jsonb_build_object('time','08:00','weekdays',jsonb_build_array(1,2,3,4,5,6,7)))));
 raise exception 'Other elder changed medication';
 exception when insufficient_privilege then null; end;
 begin
 perform public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date,'taken');
 raise exception 'Other elder recorded dose';
 exception when insufficient_privilege then null; end;
 begin
 perform public.care_archive_medication((select value::uuid from care_test_values where name='med'));
 raise exception 'Other elder archived medication';
 exception when insufficient_privilege then null; end;
 begin
 perform public.care_revoke_link((select value::uuid from care_test_values where name='link'));
 raise exception 'Other elder revoked link';
 exception when insufficient_privilege then null; end;
 begin
 perform public.care_save_medication(jsonb_build_object('name','Forged schedule','dosage','One','schedules',jsonb_build_array(jsonb_build_object('id',(select value from care_test_values where name='schedule'),'time','08:00','weekdays',jsonb_build_array(1,2,3,4,5,6,7)))));
 raise exception 'Other elder attached foreign schedule';
 exception when insufficient_privilege then null; end;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
insert into public.care_zones(elder_id,name,latitude,longitude,radius_meters)
 values(auth.uid(),'Second safe place',29,29,100);
insert into public.care_locations(elder_id,latitude,longitude,accuracy,captured_at)
 values(auth.uid(),30,31,5,now());
do $$ begin
 if exists(select 1 from public.care_alerts where kind='safeZoneExit') then raise exception 'Inside one safe zone triggered outside-another false alarm'; end if;
end $$;
update public.care_locations set latitude=29,longitude=29,captured_at=now() where elder_id=auth.uid();
do $$ begin
 if exists(select 1 from public.care_alerts where kind='safeZoneExit') then raise exception 'Inside second safe zone triggered false alarm'; end if;
end $$;
do $$ begin
 begin
 perform public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date-1,'taken');
 raise exception 'Dose recorded before medication start';
 exception when check_violation then null; end;
 begin
 perform public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date+1,'taken');
 raise exception 'Future dose accepted';
 exception when check_violation then null; end;
 begin
 perform public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date,'invented');
 raise exception 'Invalid dose status accepted';
 exception when check_violation then null; end;
end $$;
select public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date,'taken');
select public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date,'missed');
do $$ begin if(select count(*) from public.care_doses)<>1 then raise exception 'Duplicate schedule/day dose'; end if; end $$;
update public.care_locations set latitude=30.1,longitude=31,accuracy=5,captured_at=now() where elder_id=auth.uid();
do $$ begin if not exists(select 1 from public.care_alerts where kind='safeZoneExit') then raise exception 'Real GPS zone exit not detected'; end if; end $$;
insert into public.care_locations(elder_id,latitude,longitude,accuracy,captured_at) values(auth.uid(),30.2,31,5,now())
 on conflict(elder_id) do update set latitude=excluded.latitude,captured_at=excluded.captured_at;
do $$ begin
 if(select count(*) from public.care_alerts where kind='safeZoneExit' and resolved_at is null)<>1 then raise exception 'Repeated GPS update duplicated active zone alert'; end if;
end $$;
select public.care_archive_medication((select value::uuid from care_test_values where name='med'));
do $$ begin
 if(select count(*) from public.care_doses)<>1 then raise exception 'Archiving medication deleted dose history'; end if;
 if not exists(select 1 from public.care_schedules where id=(select value::uuid from care_test_values where name='schedule') and archived) then raise exception 'Archiving did not retire schedule'; end if;
 begin
 perform public.care_record_dose((select value::uuid from care_test_values where name='schedule'),(now() at time zone 'Africa/Cairo')::date,'taken');
 raise exception 'Archived schedule accepted a new dose';
 exception when insufficient_privilege then null; end;
end $$;

select public.care_revoke_link((select value::uuid from care_test_values where name='link'));
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
do $$ begin
 if exists(select 1 from public.care_medications) or exists(select 1 from public.care_contacts) or exists(select 1 from public.care_zones) then raise exception 'Revocation retained medical access'; end if;
 if exists(select 1 from public.profiles where id='10000000-0000-4000-8000-000000000001') then raise exception 'Revocation retained profile access'; end if;
 begin
 insert into public.care_zones(elder_id,name,latitude,longitude,radius_meters) values('10000000-0000-4000-8000-000000000001','Forged',30,31,100);
 raise exception 'Revoked caregiver edited zone';
 exception when insufficient_privilege then null; end;
 for i in 1..10 loop perform public.care_preview_link('INVALID'); end loop;
 if(public.care_preview_link('INVALID')->>'error')<>'rate_limited' then raise exception 'Attempt throttling failed'; end if;
end $$;
-- Check issuance invalidates previous codes and expiry is enforced server side.
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
insert into care_test_values values('old_code',public.care_issue_link_code()->>'code');
insert into care_test_values values('new_code',public.care_issue_link_code()->>'code');
reset role;
update care_private.link_codes set expires_at=now()-interval '1 second'
 where code_hash=encode(extensions.digest((select value from care_test_values where name='new_code'),'sha256'),'hex');
delete from care_private.link_attempts where user_id='10000000-0000-4000-8000-000000000003';
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
do $$ begin
 if(public.care_preview_link((select value from care_test_values where name='old_code'))->>'error')<>'invalid_code' then raise exception 'Replaced code remained valid'; end if;
 if(public.care_redeem_link((select value from care_test_values where name='new_code'),'Family')->>'error')<>'invalid_code' then raise exception 'Expired code redeemed'; end if;
end $$;
rollback;
