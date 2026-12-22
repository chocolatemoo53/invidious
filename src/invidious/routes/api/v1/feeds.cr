module Invidious::Routes::API::V1::Feeds
  def self.trending(env)
    locale = env.get("preferences").as(Preferences).locale

    env.response.content_type = "application/json"

    region = env.params.query["region"]?
    trending_type = env.params.query["type"]?

    begin
      trending, _ = Invidious::Feeds::Trending.fetch(trending_type, region, locale)
    rescue ex
      return Errors.error_json(500, ex)
    end

    videos = JSON.build do |json|
      json.array do
        trending.each do |video|
          video.to_json(locale, json)
        end
      end
    end

    videos
  end

  def self.categories(env)
    env.response.content_type = "application/json"

    begin
      games = Invidious::Feeds::Categories.games(env.params.query["region"]?)
    rescue ex
      LOGGER.warn("categories: could not fetch games: #{ex.message}")
      games = [] of Invidious::Feeds::Categories::Game
    end

    JSON.build do |json|
      json.array do
        Invidious::Feeds::Categories::TOPICS.each do |id, category|
          json.object do
            json.field "id", id
            json.field "title", category.title
            json.field "type", "topic"
            json.field "thumbnail", nil
          end
        end

        games.each do |game|
          json.object do
            json.field "id", game.id
            json.field "title", game.title
            json.field "type", "game"
            json.field "thumbnail", game.thumbnail
          end
        end
      end
    end
  end

  def self.category(env)
    locale = env.get("preferences").as(Preferences).locale

    env.response.content_type = "application/json"

    begin
      videos = Invidious::Feeds::Categories.fetch(env.params.url["id"], env.params.query["region"]?)
    rescue ex
      return Errors.error_json(500, ex)
    end

    return Errors.error_json(404, "Category does not exist.") if videos.nil?
    return Errors.error_json(503, "YouTube returned no videos for this category.") if videos.empty?

    JSON.build do |json|
      json.array do
        videos.each(&.to_json(locale, json))
      end
    end
  end

  def self.popular(env)
    locale = env.get("preferences").as(Preferences).locale

    env.response.content_type = "application/json"

    if !CONFIG.popular_enabled
      error_message = {"error" => "Administrator has disabled this endpoint."}.to_json
      haltf env, 403, error_message
    end

    JSON.build do |json|
      json.array do
        popular_videos.each do |video|
          video.to_json(locale, json)
        end
      end
    end
  end
end
