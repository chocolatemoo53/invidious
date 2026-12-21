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
  end
end
