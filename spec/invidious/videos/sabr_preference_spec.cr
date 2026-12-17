require "../../spec_helper"
require "../../../src/invidious/videos/video_preferences"

SAVED_COMPANIONS = CONFIG.invidious_companion
ACTIVE_COMPANIONS = [Config::CompanionConfig.from_yaml("{}")]

IOS_15_5 = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Mobile/15E148 Safari/604.1"
IPADOS_15_5 = "Mozilla/5.0 (iPad; CPU OS 15_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Mobile/15E148 Safari/604.1"
IOS_17_0 = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
IOS_17_1 = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.1 Mobile/15E148 Safari/604.1"
IOS_17_2 = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.2 Mobile/15E148 Safari/604.1"
IOS_27_0 = "Mozilla/5.0 (iPhone; CPU iPhone OS 27_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.0 Mobile/15E148 Safari/604.1"
MACOS_SAFARI = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Safari/605.1.15"
CHROME_ANDROID = "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36"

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
  before_each { CONFIG.invidious_companion = ACTIVE_COMPANIONS }
  after_each { CONFIG.invidious_companion = SAVED_COMPANIONS }

  it "keeps the existing playback preference on iOS 15.5" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "high"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_15_5)

    expect(result.quality).to eq("high")
  end

  it "moves the default DASH preference off iOS 15.5" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "dash"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_15_5)

    expect(result.quality).to eq("medium")
  end

  it "moves the default DASH preference off iPadOS 15.5" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "dash"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IPADOS_15_5)

    expect(result.quality).to eq("medium")
  end

  it "keeps an explicit DASH quality on iOS 15.5" do
    query = HTTP::Params.parse("quality=dash")
    params = Invidious::Videos.process_video_params(query, nil)
    result = Invidious::Videos.prefer_dash_on_webkit(params, query, IOS_15_5)

    expect(result.quality).to eq("dash")
  end

  it "keeps a Medium preference on iOS 17.0" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "medium"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_17_0)

    expect(result.quality).to eq("medium")
  end

  it "prefers DASH on iOS 17.2 WebKit" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "medium"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_17_2)

    expect(result.quality).to eq("dash")
    expect(result.quality_dash).to eq("360p")
  end

  it "prefers DASH on modern iOS WebKit" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "high"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_27_0)

    expect(result.quality).to eq("dash")
    expect(result.quality_dash).to eq("360p")
  end

  it "prefers DASH on macOS Safari" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "medium"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), MACOS_SAFARI)

    expect(result.quality).to eq("dash")
  end

  it "leaves non-WebKit browsers alone" do
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "medium"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), CHROME_ANDROID)

    expect(result.quality).to eq("medium")
  end

  it "does nothing without a companion" do
    CONFIG.invidious_companion = [] of Config::CompanionConfig
    params = Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil)
    params.quality = "dash"
    result = Invidious::Videos.prefer_dash_on_webkit(params, HTTP::Params.parse(""), IOS_15_5)

    expect(result.quality).to eq("dash")
  end

  it "flags only pre-17.1 WebKit as legacy" do
    expect(Invidious::Videos.legacy_webkit_playback?(IOS_15_5)).to be_true
    expect(Invidious::Videos.legacy_webkit_playback?(IPADOS_15_5)).to be_true
    expect(Invidious::Videos.legacy_webkit_playback?(IOS_17_0)).to be_true
    expect(Invidious::Videos.legacy_webkit_playback?(IOS_17_1)).to be_false
    expect(Invidious::Videos.legacy_webkit_playback?(IOS_17_2)).to be_false
    expect(Invidious::Videos.legacy_webkit_playback?(MACOS_SAFARI)).to be_false
    expect(Invidious::Videos.legacy_webkit_playback?(CHROME_ANDROID)).to be_false
    expect(Invidious::Videos.legacy_webkit_playback?(nil)).to be_false
  end
end

Spectator.describe "force_local" do
  after_each { CONFIG.force_local = true }

  it "proxies every video when forced, even if asked not to" do
    CONFIG.force_local = true
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse(""), nil).local).to be_true
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("local=false"), nil).local).to be_true
  end

  it "leaves the choice to the visitor when not forced" do
    CONFIG.force_local = false
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("local=true"), nil).local).to be_true
    expect(Invidious::Videos.process_video_params(HTTP::Params.parse("local=false"), nil).local).to be_false
  end
end
