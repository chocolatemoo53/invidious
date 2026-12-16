require "spectator"
require "../../src/invidious/http_server/utils"

{% unless @top_level.has_constant?(:HOST_URL) %}
  HOST_URL = "https://example.org"
{% end %}

Spectator.describe Invidious::HttpServer::Utils do
  it "leaves an already proxied video URL as it is" do
    once = described_class.proxy_video_url("https://rr1---sn-test.googlevideo.com/videoplayback?itag=137")
    expect(once).to eq("/videoplayback?itag=137&host=rr1---sn-test.googlevideo.com")
    expect(described_class.proxy_video_url(once)).to eq(once)
  end
end
