module Invidious::Frontend::LinkPreview
  extend self

  MAX_BYTES  = 25_000_000_i64
  MAX_HEIGHT =            720

  alias Format = Hash(String, JSON::Any)

  def formats(video_streams : Array(Format), audio_streams : Array(Format)) : {Format, Format}?
    audio = audio_streams
      .select { |f| usable?(f, "mp4a") && f["audioTrack"]?.try(&.["audioIsDefault"]?.try(&.as_bool?)) != false }
      .max_by? { |f| f["bitrate"]?.try(&.as_i?) || 0 }
    return if audio.nil?

    room = MAX_BYTES - bytes(audio)
    video = video_streams
      .select { |f| usable?(f, "avc1") && height(f) <= MAX_HEIGHT && bytes(f) <= room }
      .max_by? { |f| height(f) }
    return if video.nil?

    {video, audio}
  end

  def path(formats : {Format, Format}) : String
    video, audio = formats.map { |f| URI.encode_www_form(HttpServer::Utils.proxy_video_url(f["url"].as_s).split("?", 2)[1]) }
    "/videoplayback/remux?f=mp4&whole=1&v=#{video}&a=#{audio}"
  end

  def height(format : Format) : Int32
    format["height"]?.try(&.as_i?) || 0
  end

  private def usable?(format : Format, codec : String) : Bool
    url = format["url"]?.try(&.as_s?) || ""
    format["mimeType"].as_s.includes?(codec) && url.includes?("/videoplayback?") && bytes(format) > 0
  end

  private def bytes(format : Format) : Int64
    format["contentLength"]?.try { |size| size.as_s?.try(&.to_i64?) || size.as_i64? } || 0_i64
  end
end
