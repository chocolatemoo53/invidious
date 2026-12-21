require "../../parsers_helper.cr"

Spectator.describe "video disclosures" do
  def parse(badges = [] of String, made_header : String? = nil, player = {} of String => JSON::Any)
    sections = made_header ? [{"howThisWasMadeSectionViewModel" => {"bodyHeader" => {"content" => made_header}}}] : [] of String
    next_response = JSON.parse({
      "contents" => {"twoColumnWatchNextResults" => {"results" => {"results" => {"contents" => [
        {"videoPrimaryInfoRenderer" => {"badges" => badges.map { |label| {"metadataBadgeRenderer" => {"label" => label}} }}},
        {"videoSecondaryInfoRenderer" => {} of String => String},
      ]}}}},
      "engagementPanels" => [
        {"engagementPanelSectionListRenderer" => {"content" => {"structuredDescriptionContentRenderer" => {"items" => sections}}}},
      ],
    }.to_json).as_h

    info = Invidious::Videos::Parser.parse_video_info("OY2x0TyKzIQ", player.merge(next_response))
    Video.new({id: "OY2x0TyKzIQ", info: info, updated: Time.utc})
  end

  it "recognizes videos YouTube labels as made with AI" do
    video = parse(["AI"], "Made with AI")
    expect(video.ai_made).to be_true
    expect(video.paid_promotion).to be_false
  end

  it "does not count other disclosures as AI" do
    expect(parse(made_header: "Auto-dubbed").ai_made).to be_false
    expect(parse(made_header: "Captured with a camera").ai_made).to be_false
    expect(parse(["Unlisted"]).ai_made).to be_false
  end

  it "recognizes paid promotion" do
    player = JSON.parse(%({"paidContentOverlay":{"paidContentOverlayRenderer":{"text":{"simpleText":"Includes paid promotion"}}}})).as_h
    video = parse(player: player)
    expect(video.paid_promotion).to be_true
    expect(video.ai_made).to be_false
  end

  it "reports neither for ordinary videos and for entries cached before the tags existed" do
    video = parse
    expect(video.ai_made).to be_false
    expect(video.paid_promotion).to be_false

    old = Video.new({id: "OY2x0TyKzIQ", info: {} of String => JSON::Any, updated: Time.utc})
    expect(old.paid_promotion).to be_false
    expect(old.end_cards).to be_nil
  end

  it "lists the end cards with their timings" do
    player = JSON.parse(%({"endscreen":{"endscreenRenderer":{"startMs":"944813","elements":[
      {"endscreenElementRenderer":{"style":"CHANNEL","startMs":"944813","endMs":"950549","title":{"simpleText":"Linus Tech Tips"},"endpoint":{"browseEndpoint":{"browseId":"UCXuqSBlHAE6Xw-yeJA0Tunw"}}}},
      {"endscreenElementRenderer":{"style":"VIDEO","startMs":"944813","endMs":"950549","title":{"simpleText":"Next one"},"endpoint":{"watchEndpoint":{"videoId":"X4-p_k3EOiQ"}}}},
      {"endscreenElementRenderer":{"style":"WEBSITE","startMs":"944813","endMs":"950549","title":{"simpleText":"Shop"},"endpoint":{"urlEndpoint":{"url":"https://www.youtube.com/redirect?event=endscreen&q=https%3A%2F%2Fshop.example%2Fa%3Fb%3D1"}}}},
      {"endscreenElementRenderer":{"style":"VIDEO"}}
    ]}}})).as_h
    cards = parse(player: player).end_cards.not_nil!

    expect(cards.size).to eq(3)
    expect(cards[0]["type"]).to eq("channel")
    expect(cards[0]["authorId"]).to eq("UCXuqSBlHAE6Xw-yeJA0Tunw")
    expect(cards[1]["videoId"]).to eq("X4-p_k3EOiQ")
    expect(cards[1]["title"]).to eq("Next one")
    expect(cards[1]["startMs"]).to eq(944813)
    expect(cards[1]["endMs"]).to eq(950549)
    expect(cards[2]["url"]).to eq("https://shop.example/a?b=1")
  end

  it "tells a video without end cards apart from one YouTube gave no answer for" do
    expect(parse(player: JSON.parse(%({"endscreen":null})).as_h).end_cards).to eq([] of JSON::Any)
    expect(parse.end_cards).to be_nil
  end
end
