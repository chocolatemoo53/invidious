module Invidious::Routes::API::V1::UserData
  MAX_KEYS       = 100
  MAX_VALUE_SIZE = 64 * 1024
  KEY_REGEX      = /\A[A-Za-z0-9_.\-]{1,128}\z/

  def self.list(env)
    env.response.content_type = "application/json"
    user = env.get("user").as(User)

    entries = Invidious::Database::UserData.select_all(user.email)

    JSON.build do |json|
      json.object do
        entries.each do |(key, value)|
          json.field(key) { json.raw(value) }
        end
      end
    end
  end

  def self.get(env)
    env.response.content_type = "application/json"
    user = env.get("user").as(User)

    key = env.params.url["key"]
    return Errors.error_json(400, "Invalid key") unless KEY_REGEX.matches?(key)

    value = Invidious::Database::UserData.select(user.email, key)
    return Errors.error_json(404, "Key not found") unless value

    value
  end

  def self.set(env)
    env.response.content_type = "application/json"
    user = env.get("user").as(User)

    key = env.params.url["key"]
    return Errors.error_json(400, "Invalid key") unless KEY_REGEX.matches?(key)
    buffer = IO::Memory.new
    if body = env.request.body
      IO.copy(body, buffer, MAX_VALUE_SIZE + 1)
    end

    if buffer.bytesize > MAX_VALUE_SIZE
      return Errors.error_json(413, "Value cannot be larger than #{MAX_VALUE_SIZE} bytes")
    end

    value = buffer.to_s

    begin
      raise JSON::ParseException.new("Invalid UTF-8", 0, 0) unless value.valid_encoding?
      JSON.parse(value)
    rescue JSON::ParseException
      return Errors.error_json(400, "Body must be valid JSON")
    end

    if !Invidious::Database::UserData.upsert(user.email, key, value, MAX_KEYS)
      return Errors.error_json(400, "Cannot store more than #{MAX_KEYS} keys")
    end

    env.response.status_code = 204
  end

  def self.delete(env)
    env.response.content_type = "application/json"
    user = env.get("user").as(User)

    key = env.params.url["key"]
    return Errors.error_json(400, "Invalid key") unless KEY_REGEX.matches?(key)

    Invidious::Database::UserData.delete(user.email, key)
    env.response.status_code = 204
  end

  def self.clear(env)
    user = env.get("user").as(User)

    Invidious::Database::UserData.delete_all(user.email)
    env.response.status_code = 204
  end
end
