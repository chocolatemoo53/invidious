require "json"

struct VideoMusic
  include JSON::Serializable

  property song : String
  property album : String
  property artist : String
  property license : String

  def initialize(@song : String, @album : String, @artist : String, @license : String)
  end

  def self.offered_on_youtube_music?(player_response : Hash(String, JSON::Any)) : Bool?
    messages = player_response["messages"]?.try &.as_a?
    return nil if messages.nil? || messages.empty?

    messages.to_json.includes?("https://music.youtube.com")
  end

  def self.audio_streams(video_id : String) : Array(Hash(String, String))
    {
      {"140", "m4a", %(audio/mp4; codecs="mp4a.40.2")},
      {"251", "webm", %(audio/webm; codecs="opus")},
    }.map do |itag, container, type|
      {
        "url"       => "/latest_version?id=#{video_id}&itag=#{itag}&local=true",
        "type"      => type,
        "container" => container,
        "itag"      => itag,
      }
    end.to_a
  end
end
