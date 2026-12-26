CREATE TABLE IF NOT EXISTS public.channel_shorts
(
  id text NOT NULL,
  CONSTRAINT channel_shorts_id_key PRIMARY KEY (id)
);

GRANT ALL ON TABLE public.channel_shorts TO current_user;
