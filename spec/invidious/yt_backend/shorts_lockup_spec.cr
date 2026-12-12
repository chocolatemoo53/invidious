require "../../parsers_helper.cr"

Spectator.describe "shorts lockup parser" do
  def short(overlay : String)
    item = parse_item(JSON.parse(%({"richItemRenderer": {"content": {"shortsLockupViewModel": {"onTap": {"innertubeCommand": {"reelWatchEndpoint": {"videoId": "abcdefghijk"}}}, "overlayMetadata": #{overlay}}}}})), "Author", "UCxxxxxxxxxxxxxxxxxxxxxx")
    item.as(SearchVideo)
  end

  it "reads the view count from the second row" do
    item = short(%({"primaryText": {"content": "A short"}, "secondRow": {"metadataParts": [{"text": {"content": "3.4M views"}}]}}))
    expect(item.title).to eq("A short")
    expect(item.views).to eq(3_400_000)
  end

  it "skips the members-only label in the second row" do
    item = short(%({"primaryText": {"content": "A short"}, "secondRow": {"metadataParts": [{"text": {"content": "✪ Members only"}}, {"text": {"content": "12K views"}}]}}))
    expect(item.views).to eq(12_000)
  end

  it "still reads the old secondaryText view count" do
    item = short(%({"primaryText": {"content": "A short"}, "secondaryText": {"content": "1.2K views"}}))
    expect(item.views).to eq(1200)
  end

  it "lists a short with zero views when there is no view count" do
    item = short(%({"primaryText": {"content": "A short"}}))
    expect(item.id).to eq("abcdefghijk")
    expect(item.views).to eq(0)
  end
end
