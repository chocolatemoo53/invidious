module Invidious::Routes::API::V1::Search
  def self.search(env)
    locale = env.get("preferences").as(Preferences).locale
    region = env.params.query["region"]?

    env.response.content_type = "application/json"

    query = Invidious::Search::Query.new(env.params.query, :regular, region)

    begin
      search_results = query.process
      if query.requires_age_verification?
        return Errors.error_json(400, "Youtube requires age verification for this search. Try rephrasing your search query to get results.")
      end
    rescue ex
      return Errors.error_json(400, ex)
    end

    JSON.build do |json|
      json.array do
        search_results.each do |item|
          item.to_json(locale, json)
        end
      end
    end
  end

  def self.search_suggestions(env)
    preferences = env.get("preferences").as(Preferences)
    region = env.params.query["region"]? || preferences.region

    env.response.content_type = "application/json"

    query = env.params.query["q"]? || ""

    begin
      path = "/complete/search?client=firefox&ds=yt&ie=utf-8&oe=utf-8&hl=en&gl=#{region}&q=#{URI.encode_www_form(query)}"
      body = JSON.parse(fetch_suggestions(path)).as_a
      suggestions = body[1].as_a

      JSON.build do |json|
        json.object do
          json.field "query", body[0].as_s
          json.field "suggestions" do
            json.array do
              suggestions.each do |suggestion|
                json.string suggestion.as_s
              end
            end
          end
        end
      end
    rescue ex
      return Errors.error_json(500, ex)
    end
  end

  private def self.fetch_suggestions(path : String) : String
    client = SUGGEST_POOL.checkout
    begin
      response = client.get(path)
      return response.body if response.status_code == 200
    rescue
      client.close
    ensure
      SUGGEST_POOL.release(client)
    end

    fallback = make_client(SUGGEST_URL, force_youtube_headers: true)
    begin
      fallback.get(path).body
    ensure
      fallback.close
    end
  end

  def self.hashtag(env)
    hashtag = env.params.url["hashtag"]

    page = env.params.query["page"]?.try &.to_i? || 1

    locale = env.get("preferences").as(Preferences).locale
    region = env.params.query["region"]?
    env.response.content_type = "application/json"

    begin
      results = Invidious::Search::Hashtag.fetch_hashtag(hashtag, page, region)
    rescue ex
      return Errors.error_json(400, ex)
    end

    JSON.build do |json|
      json.object do
        json.field "results" do
          json.array do
            results.each do |item|
              item.to_json(locale, json)
            end
          end
        end
      end
    end
  end
end
