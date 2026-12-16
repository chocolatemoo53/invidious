require "../../parsers_helper"

private def caption(name, code, auto_generated = false)
  Invidious::Videos::Captions::Metadata.new(name, code, "", auto_generated)
end

Spectator.describe Invidious::Videos::Captions::Metadata do
  it "puts the interface language first, written captions before automatic ones" do
    captions = [caption("Arabic", "ar"), caption("English (auto-generated)", "en", true), caption("English", "en-GB")]
    ordered = described_class.without_preference(captions, "en-US")
    expect(ordered.map(&.name)).to eq(["English", "English (auto-generated)", "Arabic"])
  end

  it "falls back to the spoken language, not the first in the list" do
    captions = [caption("Arabic", "ar"), caption("Japanese", "ja"), caption("Japanese (auto-generated)", "ja", true)]
    ordered = described_class.without_preference(captions, "de")
    expect(ordered.map(&.name)).to eq(["Japanese", "Japanese (auto-generated)", "Arabic"])
  end

  it "keeps the list as it is when neither is known" do
    captions = [caption("Arabic", "ar"), caption("Japanese", "ja")]
    expect(described_class.without_preference(captions, "de").map(&.name)).to eq(["Arabic", "Japanese"])
  end
end
