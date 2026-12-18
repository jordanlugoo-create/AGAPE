-- PETRA · Archivos de WhatsApp que aún no están en Drive
-- Una fila por foto/video/PDF del dueño, todavía descargable (Meta guarda ~30 días)
-- y sin registro 'subido' en medios_respaldo. Lo consume el flujo de n8n.
with m as (
  select
    msg.id                                   as mensaje_id,
    l.id                                     as lead_id,
    msg.creado,
    msg.payload->0->>'type'                  as tipo,
    msg.payload->0->(msg.payload->0->>'type') as media
  from public.mensajes msg
  join public.leads l on l.telefono = msg.telefono
  where msg.rol = 'cliente'
    and msg.payload->0->>'type' in ('image','video','document')
    and msg.creado > now() - interval '30 days'
)
select
  m.mensaje_id,
  m.lead_id,
  'PET-' || m.lead_id                                  as pet,
  m.tipo,
  m.media->>'id'                                       as media_id,
  m.media->>'mime_type'                                as mime_type,
  m.media->>'filename'                                 as nombre_original,
  m.media->>'caption'                                  as caption,
  (m.creado + interval '30 days')::date                as vence,
  'PET-' || m.lead_id || '_'
    || to_char(m.creado at time zone 'America/Mexico_City', 'YYYY-MM-DD_HH24MI') || '_'
    || case m.tipo when 'image' then 'foto' when 'video' then 'video' else 'doc' end || '_'
    || m.mensaje_id || '.'
    || case
         when m.media->>'mime_type' like 'image/jpeg%' then 'jpg'
         when m.media->>'mime_type' like 'image/png%'  then 'png'
         when m.media->>'mime_type' like 'image/webp%' then 'webp'
         when m.media->>'mime_type' like 'video/mp4%'  then 'mp4'
         when m.media->>'mime_type' like 'video/3gpp%' then '3gp'
         when m.media->>'mime_type' like 'application/pdf%' then 'pdf'
         when m.media->>'mime_type' like '%wordprocessingml%' then 'docx'
         when m.media->>'mime_type' like '%spreadsheetml%' then 'xlsx'
         when m.media->>'filename' ~ '\.[A-Za-z0-9]{2,5}$' then lower(substring(m.media->>'filename' from '\.([A-Za-z0-9]{2,5})$'))
         else 'bin'
       end                                             as archivo
from m
left join public.medios_respaldo r on r.media_id = m.media->>'id'
where m.media->>'id' is not null
  and (r.media_id is null or (r.estado = 'error' and r.intentos < 5))
order by m.creado            -- los que vencen primero, primero
limit 60;
