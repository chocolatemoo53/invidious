require "json"

struct VideoMusic
  include JSON::Serializable

  property song : String
  property album : String
  property artist : String
  property license : String

  def initialize(@song : String, @album : String, @artist : String, @license : String)
  end

  def self.offered_on_youtube_music?(player_response : Hash(String, JSON::Any)) : Bool
    player_response["messages"]?.to_json.includes?("https://music.youtube.com")
  end
end
