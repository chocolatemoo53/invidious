require "spectator"
require "json"
require "../../../src/invidious/videos/music"

Spectator.describe VideoMusic do
  def player_response(url)
    Hash(String, JSON::Any).from_json({
      "messages"  => [{"mealbarPromoRenderer" => {"actionButton" => {"urlEndpoint" => {"url" => url}}}}],
      "storyUrls" => ["https://music.youtube.com"],
    }.to_json)
  end

  it "recognizes videos offered on YouTube Music" do
    expect(VideoMusic.offered_on_youtube_music?(player_response("https://music.youtube.com"))).to be_true
  end

  it "ignores other promotions" do
    expect(VideoMusic.offered_on_youtube_music?(player_response("https://www.youtube.com/premium"))).to be_false
  end

  it "does not guess when YouTube sends no promotion" do
    expect(VideoMusic.offered_on_youtube_music?({} of String => JSON::Any)).to be_nil
    expect(VideoMusic.offered_on_youtube_music?(Hash(String, JSON::Any).from_json(%({"messages":[]})))).to be_nil
  end

  it "links to the proxied original audio" do
    urls = VideoMusic.audio_streams("dQw4w9WgXcQ").map(&.["url"])
    expect(urls).to eq([
      "/latest_version?id=dQw4w9WgXcQ&itag=140&local=true",
      "/latest_version?id=dQw4w9WgXcQ&itag=251&local=true",
    ])
  end
end
