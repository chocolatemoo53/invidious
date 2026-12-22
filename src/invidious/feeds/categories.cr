module Invidious::Feeds::Categories
  extend self

  GAMING_ID    = "UCOpNcN46UbXVtpKMrmU4Abg"
  NEWS_ID      = "UCYfdidRxbB8Qhf0Nx7ioOYw"
  RECENT_GAMES = "EgZyZWNlbnQ%3D"

  record Page, title : String, browse_id : String, params : String = ""
  record Topic, title : String, query : String, duration : Search::Filters::Duration = Search::Filters::Duration::None
  record Game, id : String, title : String, thumbnail : String?

  TOPICS = {
    "gaming"        => Page.new("Gaming", GAMING_ID, "Egh0cmVuZGluZw%3D%3D"),
    "music"         => Page.new("Music", "UC-9-kyTW8ZkZNDHQJ6FgpwQ"),
    "news"          => Page.new("News", NEWS_ID),
    "sports"        => Page.new("Sports", "UCEgdi0XIXXZ-qJOFPf4JSKw"),
    "documentaries" => Topic.new("Documentaries", "documentary", Search::Filters::Duration::Long),
    "podcasts"      => Topic.new("Podcasts", "podcast", Search::Filters::Duration::Long),
    "science"       => Topic.new("Science", "science"),
    "technology"    => Topic.new("Technology", "technology review"),
    "cooking"       => Topic.new("Cooking", "cooking recipe"),
    "entertainment" => Page.new("Entertainment", NEWS_ID, "Eg1lbnRlcnRhaW5tZW500gcCCAM%3D"),
    "business"      => Page.new("Business", NEWS_ID, "EghidXNpbmVzc9IHAggE"),
    "health"        => Page.new("Health", NEWS_ID, "EgZoZWFsdGjSBwIICQ%3D%3D"),
    "world"         => Page.new("World", NEWS_ID, "EgV3b3JsZNIHAggG"),
  } of String => Page | Topic

  def games(region : String?) : Array(Game)
    parse_games(browse(GAMING_ID, "", region))
  end

  def fetch(id : String, region : String?) : Array(SearchVideo)?
    case category = TOPICS[id]?
    when Page
      parse_videos(browse(category.browse_id, category.params, region))
    when Topic
      search(category, region)
    else
      parse_videos(browse(id, RECENT_GAMES, region)) if id.matches?(/\AUC[A-Za-z0-9_-]{22}\z/)
    end
  end

  def parse_games(page : Hash(String, JSON::Any)) : Array(Game)
    games = [] of Game
    each_renderer(JSON::Any.new(page), {"gameDetailsRenderer"}) do |item|
      game = item["gameDetailsRenderer"]
      id = game.dig?("endpoint", "browseEndpoint", "browseId").try &.as_s?
      title = extract_text(game["title"]?)
      next if !id || !title
      thumbnail = game.dig?("boxArt", "thumbnails").try &.as_a.last?.try &.["url"]?.try &.as_s
      games << Game.new(id, title, thumbnail.try &.sub(/\A\/\//, "https://"))
    end
    games.uniq!(&.id)
  end

  def parse_videos(page : Hash(String, JSON::Any)) : Array(SearchVideo)
    videos = [] of SearchVideo
    each_renderer(JSON::Any.new(page), {"videoRenderer", "gridVideoRenderer", "lockupViewModel"}) do |item|
      video = parse_item(item)
      videos << video if video.is_a?(SearchVideo)
    end
    videos.uniq!(&.id)
  end

  private def browse(id : String, params : String, region : String?)
    YoutubeAPI.browse(id, params: params, client_config: client_config(region))
  end

  private def search(topic : Topic, region : String?) : Array(SearchVideo)
    filters = Search::Filters.new(
      date: Search::Filters::Date::Month,
      type: Search::Filters::Type::Video,
      duration: topic.duration,
      sort: Search::Filters::Sort::Views
    )
    parse_videos(YoutubeAPI.search(topic.query, filters.to_yt_params, client_config: client_config(region)))
  end

  private def client_config(region : String?)
    YoutubeAPI::ClientConfig.new(region: (region.presence || "US").upcase)
  end

  private def each_renderer(node : JSON::Any, names : Tuple, &block : JSON::Any ->)
    if hash = node.as_h?
      if names.any? { |name| hash.has_key?(name) }
        block.call(node)
      else
        hash.each_value { |value| each_renderer(value, names, &block) }
      end
    elsif array = node.as_a?
      array.each { |value| each_renderer(value, names, &block) }
    end
  end
end
