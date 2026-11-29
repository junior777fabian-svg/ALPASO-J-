-- Al Paso — foto de cada extra de la carta (parte 8D)
--
-- docs/ESTRUCTURA.md, N3: cada producto lleva foto. La foto va en la carpeta
-- del hostal del mismo depósito de fotos, así que valen las reglas que ya
-- existen: solo el dueño sube o borra, y cualquiera ve las fotos publicadas.
-- La ruta debe estar en la carpeta de su hostal y el archivo debe existir
-- antes de guardarla.

alter table public.products
  add column photo_path text check (photo_path is null or photo_path like lodging_id::text || '/%');

create function private.check_product_photo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.photo_path is not null and new.photo_path is distinct from old.photo_path
     and not exists (select 1 from storage.objects o
                      where o.bucket_id = 'lodging-photos' and o.name = new.photo_path) then
    raise exception 'photo_not_uploaded' using errcode = '23503';
  end if;
  return new;
end;
$$;
revoke all on function private.check_product_photo() from public, anon, authenticated;

create trigger products_check_photo
  before update of photo_path on public.products
  for each row execute function private.check_product_photo();

-- La foto se agrega después de crear el producto, con su propia acción.
grant update (photo_path) on table public.products to authenticated;
