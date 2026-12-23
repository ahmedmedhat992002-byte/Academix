-- Add optional navigation target metadata to academic_notifications
alter table public.academic_notifications
  add column if not exists target_route text,
  add column if not exists target_id text;
