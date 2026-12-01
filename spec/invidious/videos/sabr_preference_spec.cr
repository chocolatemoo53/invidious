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
