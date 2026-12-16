require "spectator"
require "json"
require "uri"
require "../../src/invidious/http_server/utils"
require "../../src/invidious/frontend/link_preview"

{% unless @top_level.has_constant?(:HOST_URL) %}
  HOST_URL = "https://example.org"
{% end %}

Spectator.describe Invidious::Frontend::LinkPreview do
  def stream(itag, codec, bytes, height = nil, url = nil)
    url ||= "https://rr1---sn-test.googlevideo.com/videoplayback?itag=#{itag}&clen=#{bytes}"
    Hash(String, JSON::Any).from_json({
      "url" => url, "mimeType" => "video/mp4; codecs=\"#{codec}\"", "contentLength" => bytes.to_s, "height" => height, "bitrate" => bytes,
    }.to_json)
  end

  let(audio) { [stream(139, "mp4a.40.5", 1_000_000), stream(140, "mp4a.40.2", 3_000_000)] }

  it "picks the tallest H.264 video that fits with the best audio" do
    videos = [stream(134, "avc1", 8_000_000, 360), stream(135, "avc1", 14_000_000, 480), stream(136, "avc1", 26_000_000, 720), stream(247, "vp9", 9_000_000, 720)]
    picked = described_class.formats(videos, audio).not_nil!
    expect(picked[0]["height"].as_i).to eq(480)
    expect(described_class.path(picked)).to contain("whole=1&v=itag%3D135")
    expect(described_class.path(picked)).to contain("&a=itag%3D140")
  end

  it "offers nothing when no plain video fits" do
    expect(described_class.formats([stream(160, "avc1", 90_000_000, 144)], audio)).to be_nil
    expect(described_class.formats([stream(134, "avc1", 8_000_000, 360, "/companion/sabr-segment?itag=134")], audio)).to be_nil
    expect(described_class.formats([stream(134, "avc1", 8_000_000, 360)], [] of Hash(String, JSON::Any))).to be_nil
  end
end
