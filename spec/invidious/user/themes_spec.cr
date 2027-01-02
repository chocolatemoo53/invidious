require "spectator"
require "json"
require "../../../src/invidious/user/imports"
require "../../../src/invidious/user/converters"

Spectator.describe Invidious::User::Converters do
  it "keeps the old values and rejects unknown themes" do
    expect(described_class.convert_theme("true")).to eq("dark")
    expect(described_class.convert_theme("false")).to eq("light")
    expect(described_class.convert_theme("")).to be_nil
    expect(described_class.convert_theme(nil)).to be_nil
    expect(described_class.convert_theme("red")).to eq("red")
    expect(described_class.convert_theme("\"><script>")).to be_nil
  end

  it "gives every theme a body class" do
    expect(described_class.theme_class("")).to eq("no-theme")
    expect(described_class.theme_class("dark")).to eq("dark-theme")
    expect(described_class.theme_class("light")).to eq("light-theme")
    expect(described_class.theme_class("high-contrast")).to eq("dark-theme colored-theme high-contrast-theme")
    expect(described_class.theme_class("blue-gray")).to eq("no-theme")
    expect(described_class.theme_class("cream")).to eq("light-theme colored-theme cream-theme")
    expect(described_class.theme_class("\"><script>")).to eq("no-theme")
  end

  it "has a name for every theme" do
    locale = JSON.parse(File.read("locales/en-US.json"))
    Invidious::User::Converters::THEMES.each_value do |color|
      expect(locale["theme_#{color}"]?).not_to be_nil
    end
  end
end
