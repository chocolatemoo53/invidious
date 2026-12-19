require "spectator"
require "json"
require "../../../src/invidious/playlists/music"

Spectator.describe Invidious::Playlists::Music do
  def page(shelf)
    Hash(String, JSON::Any).from_json({
      "contents" => {"singleColumnBrowseResultsRenderer" => {"tabs" => [
        {"tabRenderer" => {"content" => {"sectionListRenderer" => {"contents" => [shelf]}}}},
      ]}},
    }.to_json)
  end

  def card(browse_id)
    {"musicTwoRowItemRenderer" => {
      "title"              => {"runs" => [{"text" => "Country Hotlist"}]},
      "subtitle"           => {"runs" => [{"text" => "A"}, {"text" => ", "}, {"text" => "B"}]},
      "navigationEndpoint" => {"browseEndpoint" => {"browseId" => browse_id}},
      "thumbnailRenderer"  => {"musicThumbnailRenderer" => {"thumbnail" => {"thumbnails" => [{"url" => "small"}, {"url" => "large"}]}}},
    }}
  end

  def carousel(*cards)
    page({"musicCarouselShelfRenderer" => {
      "header"   => {"musicCarouselShelfBasicHeaderRenderer" => {"title" => {"runs" => [{"text" => "Hits"}]}}},
      "contents" => cards.to_a,
    }})
  end

  it "lists playlists and skips albums and mixes" do
    sections = Invidious::Playlists::Music.sections(carousel(card("VLRDCLAK5uy_abc"), card("MPREb_abc"), card("VLRDTMAK5uy_abc")))
    expect(sections).to eq([{title: "Hits", playlists: [
      {type: "playlist", title: "Country Hotlist", playlistId: "RDCLAK5uy_abc", subtitle: "A, B", playlistThumbnail: "large"},
    ]}])
  end

  it "drops sections without playlists" do
    expect(Invidious::Playlists::Music.sections(carousel(card("MPREb_abc")))).to be_empty
    expect(Invidious::Playlists::Music.sections({} of String => JSON::Any)).to be_empty
  end

  it "lists moods and genres" do
    data = page({"gridRenderer" => {
      "header" => {"gridHeaderRenderer" => {"title" => {"runs" => [{"text" => "Genres"}]}}},
      "items"  => [{"musicNavigationButtonRenderer" => {
        "buttonText"   => {"runs" => [{"text" => "Chill"}]},
        "clickCommand" => {"browseEndpoint" => {"params" => "ggMP"}},
      }}],
    }})
    expect(Invidious::Playlists::Music.categories(data)).to eq([{title: "Chill", group: "Genres", category: "ggMP"}])
  end
end
