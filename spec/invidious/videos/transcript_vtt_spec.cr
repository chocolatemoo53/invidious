require "../../parsers_helper.cr"

Spectator.describe "Invidious::Videos::Transcript.from_vtt" do
  it "parses cues and skips rolling duplicates" do
    vtt = "WEBVTT\nKind: captions\nLanguage: en\n\n00:00:00.000 --> 00:00:02.500 align:start position:0%\nBy Thursday, the<00:00:00.500><c> game</c>\n\n00:00:02.500 --> 00:00:02.510 align:start position:0%\nBy Thursday, the game\n\n00:00:02.510 --> 00:01:05.200 align:start position:0%\nBy Thursday, the game\nhad sold &amp; more\n"
    transcript = Invidious::Videos::Transcript.from_vtt(vtt, "en", true, "English (auto-generated)")

    expect(transcript.lines.size).to eq(2)
    expect(transcript.lines[0].line).to eq("By Thursday, the game")
    expect(transcript.lines[0].start_ms).to eq(0.seconds)
    expect(transcript.lines[1].line).to eq("had sold & more")
    expect(transcript.lines[1].start_ms).to eq(2.51.seconds)
    expect(transcript.lines[1].end_ms).to eq(1.minute + 5.2.seconds)
    expect(transcript.label).to eq("English (auto-generated)")
  end

  it "raises when there are no cues" do
    expect { Invidious::Videos::Transcript.from_vtt("WEBVTT\n\n", "en", false) }.to raise_error(NotFoundException)
  end
end
