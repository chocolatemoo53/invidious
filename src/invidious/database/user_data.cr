require "./base.cr"

module Invidious::Database::UserData
  extend self

  def upsert(email : String, key : String, value : String, max_keys : Int32) : Bool
    request = <<-SQL
      INSERT INTO user_data (email, key, value, updated)
      SELECT $1::text, $2::text, $3::text, now()
      WHERE EXISTS (SELECT 1 FROM user_data WHERE email = $1::text AND key = $2::text)
        OR (SELECT count(*) FROM user_data WHERE email = $1::text) < $4::integer
      ON CONFLICT (email, key) DO UPDATE
      SET value = excluded.value, updated = excluded.updated
      SQL

    PG_DB.exec(request, email, key, value, max_keys).rows_affected > 0
  end

  def select(email : String, key : String) : String?
    request = <<-SQL
      SELECT value FROM user_data
      WHERE email = $1 AND key = $2
      SQL

    PG_DB.query_one?(request, email, key, as: String)
  end

  def select_all(email : String) : Array({String, String})
    request = <<-SQL
      SELECT key, value FROM user_data
      WHERE email = $1
      ORDER BY key
      SQL

    PG_DB.query_all(request, email, as: {String, String})
  end

  def delete(email : String, key : String)
    request = <<-SQL
      DELETE FROM user_data
      WHERE email = $1 AND key = $2
      SQL

    PG_DB.exec(request, email, key)
  end

  def delete_all(email : String)
    request = <<-SQL
      DELETE FROM user_data
      WHERE email = $1
      SQL

    PG_DB.exec(request, email)
  end

  def update_email(email : String, new_email : String)
    request = <<-SQL
      UPDATE user_data
      SET email = $1
      WHERE email = $2
      SQL

    PG_DB.exec(request, new_email, email)
  end
end
