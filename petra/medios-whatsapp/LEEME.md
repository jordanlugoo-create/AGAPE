# PETRA · Rescate de fotos, videos y PDFs de WhatsApp → Drive

Copia cada archivo que mandó un dueño por WhatsApp a su carpeta `PET-XXXX` en
**Drive > Carpeta PETRA > 01 · Predios**, con el nombre
`PET-XXXX_AAAA-MM-DD_HHMM_{foto|video|doc}_{mensaje_id}.ext`.

## Plazo
Meta guarda cada archivo unos **30 días**. Estado al 18 dic 2026: **159 piezas en 42 predios**.

| Vence | Piezas |
|---|---|
| 30 dic 2026 | 1 |
| 15 ene 2027 | 21 |
| 16 ene 2027 | 135 |
| 17 ene 2027 | 2 |

## Piezas
- `pendientes.sql`: lo que aún no se ha subido. Toma hasta 60 por corrida, los que vencen primero, y reintenta los errores hasta 5 veces.
- `n8n-rescate-medios.json`: el flujo. Se importa en n8n.
- Tabla `public.medios_respaldo` (ya está creada en Supabase "Tierra capital"): bitácora por `media_id` (`subido` o `error`, con el link de Drive). Así no se duplica nada.

## Cómo funciona el flujo
1. Corre **cada noche a las 02:15** (hora de CDMX). También tiene un botón "Probar ahora".
2. Lee los pendientes de Supabase.
3. Por cada archivo:
   1. Busca la carpeta `PET-XXXX` dentro de 01 · Predios. Si no existe, la crea como `PET-XXXX · sin ubicación`. Esto aplica a 11, 2428 y 2471.
   2. Pide la URL a 360dialog: `GET https://waba-v2.360dialog.io/{media_id}`.
   3. Descarga el archivo. Para eso cambia `lookaside.fbsbx.com` por `waba-v2.360dialog.io` y manda la misma llave.
   4. Lo sube a la carpeta y lo marca como `subido` en `medios_respaldo`.
4. Si algo falla, lo marca como `error` con el motivo. A la noche siguiente se reintenta.

## Para activarlo en n8n (unos 5 min)
1. Importa el flujo: *Workflows → Import from file* → `n8n-rescate-medios.json`.
2. Conecta las 3 credenciales que pide:
   - **Postgres**: Supabase → Project Settings → Database → *Session pooler* (host, puerto 5432, usuario `postgres.ybresqclsbaybdstcaxy`, contraseña de la base, SSL).
   - **Header Auth**: nombre `D360-API-KEY`, valor = la llave de 360dialog del número de Sofía.
   - **Google Drive OAuth2**: la cuenta dueña de la Carpeta PETRA.
3. Pulsa **Probar ahora** y revisa que en `PET-XXXX` aparezcan archivos.
4. Activa el flujo. Con 60 por noche termina en 3 noches. Para acabar antes, cambia `limit 60` por `limit 200` y córrelo una vez a mano.

## Revisar avance
```sql
select estado, count(*) from medios_respaldo group by 1;
select lead_id, archivo, error from medios_respaldo where estado = 'error';
```
