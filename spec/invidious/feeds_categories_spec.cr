require "../parsers_helper.cr"
require "../../src/invidious/search/filters.cr"
require "../../src/invidious/feeds/categories.cr"

Spectator.describe Invidious::Feeds::Categories do
  it "finds videos inside shelves, once each, with their colors" do
    video = %({"videoRenderer": {"videoId": "abcdefghijk", "title": {"simpleText": "A"}, "expandableMetadata": {"expandableMetadataRenderer": {"colorData": {"darkColorPalette": {"section2Color": 4281540883}, "lightColorPalette": {"section2Color": 4294505713}}}}}})
    page = JSON.parse(%({"contents": [{"richShelfRenderer": {"contents": [#{video}, #{video}]}}]})).as_h
    videos = Invidious::Feeds::Categories.parse_videos(page)
    expect(videos.map(&.id)).to eq(["abcdefghijk"])
    expect(videos[0].card_colors.to_json).to eq(%({"dark":"#332113","light":"#f8f4f1"}))
  end

  it "leaves colors out when YouTube sends none" do
    page = JSON.parse(%({"contents": [{"gridVideoRenderer": {"videoId": "abcdefghijk", "title": {"simpleText": "A"}}}]})).as_h
    expect(Invidious::Feeds::Categories.parse_videos(page)[0].card_colors).to be_nil
  end

  it "names both channels of a collaboration and links the first" do
    first = "UCrCp2upFOCeoUgoAd7CI9lA"
    second = "UCVDwDg4U4I-1YoaKw_Zf0TA"
    page = JSON.parse(%({"contents": [{"lockupViewModel": {
      "contentType": "LOCKUP_CONTENT_TYPE_VIDEO", "contentId": "abcdefghijk",
      "contentImage": {"thumbnailViewModel": {"image": {"sources": [{"url": "https://i.ytimg.com/a.jpg"}]}, "overlays": [{"thumbnailBottomOverlayViewModel": {"badges": [{"thumbnailBadgeViewModel": {"text": "2:28"}}]}}]}},
      "metadata": {"lockupMetadataViewModel": {"title": {"content": "A"},
        "image": {"avatars": [{"browseEndpoint": {"browseId": "#{first}"}}, {"browseEndpoint": {"browseId": "#{second}"}}]},
        "metadata": {"contentMetadataViewModel": {"metadataRows": [{"metadataParts": [{"text": {"content": "Emi Blue and Psycodelia Music "}}]}, {"metadataParts": [{"text": {"content": "20M views"}}, {"text": {"content": "2 months ago"}}]}]}}}}
    }}]})).as_h
    video = Invidious::Feeds::Categories.parse_videos(page)[0]
    expect(video.author).to eq("Emi Blue and Psycodelia Music")
    expect(video.ucid).to eq(first)
    expect(video.views).to eq(20_000_000)
  end

  it "reads the games and skips cards without a page" do
    page = JSON.parse(%({"contents": [
      {"gameCardRenderer": {"game": {"gameDetailsRenderer": {"title": {"simpleText": "Minecraft"}, "boxArt": {"thumbnails": [{"url": "//yt3.googleusercontent.com/a"}]}, "endpoint": {"browseEndpoint": {"browseId": "UCQvWX73GQygcwXOTSf_VDVg"}}}}}},
      {"gameCardRenderer": {"game": {"gameDetailsRenderer": {"title": {"simpleText": "Broken"}}}}}
    ]})).as_h
    games = Invidious::Feeds::Categories.parse_games(page)
    expect(games.map(&.title)).to eq(["Minecraft"])
    expect(games[0].thumbnail).to eq("https://yt3.googleusercontent.com/a")
  end
end
