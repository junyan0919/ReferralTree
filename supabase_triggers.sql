-- Function to automatically create a profile when a new user signs up
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, name, tenant_id, referral_code, parent_id, path, is_boss)
  values (
    new.id,
    new.email,
    new.raw_user_meta_data->>'name',
    (new.raw_user_meta_data->>'tenant_id')::uuid,
    new.raw_user_meta_data->>'referral_code',
    case 
      when new.raw_user_meta_data->>'parent_id' = 'null' then null
      when new.raw_user_meta_data->>'parent_id' is null then null
      else (new.raw_user_meta_data->>'parent_id')::uuid
    end,
    -- If path is 'PENDING', we default to the user ID (for bosses) or just leave it to be updated by client
    -- But for safety, let's default to ID if null/pending so it's not empty.
    coalesce(new.raw_user_meta_data->>'path', new.id::text),
    (new.raw_user_meta_data->>'is_boss')::boolean
  );
  return new;
end;
$$ language plpgsql security definer;

-- Create the trigger
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();