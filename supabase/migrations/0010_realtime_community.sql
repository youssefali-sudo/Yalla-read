-- Enable live channel and direct-message updates.
do $$ begin
 alter publication supabase_realtime add table public.channel_posts;
exception when duplicate_object then null;
end $$;
do $$ begin
 alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
end $$;
