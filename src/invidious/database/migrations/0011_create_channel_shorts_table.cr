module Invidious::Database::Migrations
  class CreateChannelShortsTable < Migration
    version 11

    def up(conn : DB::Connection)
      conn.exec <<-SQL
        CREATE TABLE IF NOT EXISTS public.channel_shorts
        (
          id text NOT NULL,
          CONSTRAINT channel_shorts_id_key PRIMARY KEY (id)
        );
        SQL

      conn.exec <<-SQL
        GRANT ALL ON TABLE public.channel_shorts TO current_user;
        SQL
    end
  end
end
