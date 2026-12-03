module Invidious::ResponseCache
  extend self

  @@client : ::Redis::Client? = nil

  def enabled? : Bool
    CONFIG.video_cache.enabled && CONFIG.video_cache.backend.redis?
  end

  private def client : ::Redis::Client?
    return nil unless enabled?
    @@client ||= ::Redis::Client.new(CONFIG.redis_url)
  end

  def fetch(key : String, ttl : Int32, & : -> Hash(String, JSON::Any)) : Hash(String, JSON::Any)
    if cached = read(key)
      return cached
    end
    response = yield
    write(key, response, ttl) unless response.empty? || response.has_key?("alerts")
    response
  end

  private def read(key : String) : Hash(String, JSON::Any)?
    cached = client.try &.get(key)
    return nil if cached.nil?
    if CONFIG.video_cache.compress && cached[0]? != '{'
      cached = Invidious::Database::Videos::CacheCompression.decompress(cached)
    end
    Hash(String, JSON::Any).from_json(cached.not_nil!)
  rescue ex
    LOGGER.warn("Response cache: read failed for #{key}: #{ex.message}")
    nil
  end

  private def write(key : String, response : Hash(String, JSON::Any), ttl : Int32)
    cache = client
    return if cache.nil?
    value = response.to_json
    value = Invidious::Database::Videos::CacheCompression.compress(value) if CONFIG.video_cache.compress
    cache.set(key, value, ex: ttl)
  rescue ex
    LOGGER.warn("Response cache: write failed for #{key}: #{ex.message}")
  end
end
