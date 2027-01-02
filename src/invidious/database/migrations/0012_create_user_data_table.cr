module Invidious::Database::Migrations
  class CreateUserDataTable < Migration
    version 12

    def up(conn : DB::Connection)
      conn.exec <<-SQL
        CREATE TABLE IF NOT EXISTS public.user_data
        (
          email text NOT NULL,
          key text NOT NULL,
          value text NOT NULL,
          updated timestamp with time zone NOT NULL,
          CONSTRAINT user_data_pkey PRIMARY KEY (email, key)
        );
        SQL

      conn.exec <<-SQL
        GRANT ALL ON TABLE public.user_data TO current_user;
        SQL
    end
  end
end
