CREATE TABLE IF NOT EXISTS public.user_data
(
  email text NOT NULL,
  key text NOT NULL,
  value text NOT NULL,
  updated timestamp with time zone NOT NULL,
  CONSTRAINT user_data_pkey PRIMARY KEY (email, key)
);

GRANT ALL ON TABLE public.user_data TO current_user;
