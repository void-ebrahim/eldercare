-- Follow-up only if care_schema.sql was applied before the union-of-zones fix.
create or replace function care_private.location_zone_alert() returns trigger
language plpgsql security definer set search_path='' as $$
declare
  z public.care_zones;
  distance_m double precision;
  has_zone boolean=false;
begin
  for z in select * from public.care_zones where elder_id=new.elder_id and enabled loop
    has_zone=true;
    distance_m=6371000*2*asin(sqrt(least(1.0,
      power(sin(radians(new.latitude-z.latitude)/2),2)+
      cos(radians(z.latitude))*cos(radians(new.latitude))*power(sin(radians(new.longitude-z.longitude)/2),2))));
    if distance_m<=z.radius_meters+coalesce(new.accuracy,0) then
      return new;
    end if;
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
