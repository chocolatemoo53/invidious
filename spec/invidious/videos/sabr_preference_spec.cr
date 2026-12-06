require "../../spec_helper"
require "../../../src/invidious/videos/video_preferences"

CONFIG = Config.from_yaml(File.open("config/config.example.yml"))

Spectator.describe "sabr preference" do
  it "is off unless asked for" do
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil).sabr).to be_false
  end

  it "is turned on by the sabr param" do
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("sabr=1"), nil).sabr).to be_true
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("sabr=true"), nil).sabr).to be_true
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("sabr=0"), nil).sabr).to be_false
  end
end

Spectator.describe "WebKit playback preference" do
  it "keeps the existing playback preference on iOS 15.5" do
    original_companions = CONFIG.invidious_companion
    CONFIG.invidious_companion = [Config::CompanionConfig.new]

    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "high"
    result = Invidious::Videos.prefer_dash_on_webkit(
      params,
      HTTP::Params.parse(""),
      "Mozilla/5.0 (iPhone; CPU iPhone OS 15_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Mobile/15E148 Safari/604.1"
    )

    expect(result.quality).to eq("high")
  ensure
    CONFIG.invidious_companion = original_companions
  end

  it "keeps the existing playback preference on iOS 17.0" do
    original_companions = CONFIG.invidious_companion
    CONFIG.invidious_companion = [Config::CompanionConfig.new]

    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "high"
    result = Invidious::Videos.prefer_dash_on_webkit(
      params,
      HTTP::Params.parse(""),
      "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
    )

    expect(result.quality).to eq("high")
  ensure
    CONFIG.invidious_companion = original_companions
  end

  it "prefers DASH on modern iOS WebKit" do
    original_companions = CONFIG.invidious_companion
    CONFIG.invidious_companion = [Config::CompanionConfig.new]

    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "high"
    result = Invidious::Videos.prefer_dash_on_webkit(
      params,
      HTTP::Params.parse(""),
      "Mozilla/5.0 (iPhone; CPU iPhone OS 27_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.0 Mobile/15E148 Safari/604.1"
    )

    expect(result.quality).to eq("dash")
    expect(result.quality_dash).to eq("360p")
  ensure
    CONFIG.invidious_companion = original_companions
  end
end
