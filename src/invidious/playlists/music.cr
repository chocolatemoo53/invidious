module Invidious::Playlists::Music
  extend self

  alias Playlist = NamedTuple(type: String, title: String, playlistId: String, subtitle: String, playlistThumbnail: String?)
  alias Section = NamedTuple(title: String, playlists: Array(Playlist))
  alias Category = NamedTuple(title: String, group: String, category: String)

  PLAYLIST_BROWSE_ID = /\AVL((?:PL|OLAK5uy_|RDCLAK5uy_)[A-Za-z0-9_-]+)\z/

  def sections(page : Hash(String, JSON::Any)) : Array(Section)
    shelves(page).compact_map do |shelf|
      playlists = shelf_items(shelf).compact_map do |item|
        item["musicTwoRowItemRenderer"]?.try { |renderer| parse_playlist(renderer) }
      end
      {title: shelf_title(shelf), playlists: playlists} if !playlists.empty?
    end
  end

  def categories(page : Hash(String, JSON::Any)) : Array(Category)
    shelves(page).flat_map do |shelf|
      shelf_items(shelf).compact_map do |item|
        button = item["musicNavigationButtonRenderer"]?
        category = button.try &.dig?("clickCommand", "browseEndpoint", "params").try &.as_s?
        {title: text(button.try &.["buttonText"]?), group: shelf_title(shelf), category: category} if category
      end
    end
  end

  private def parse_playlist(renderer : JSON::Any) : Playlist?
    browse_id = renderer.dig?("navigationEndpoint", "browseEndpoint", "browseId").try &.as_s?
    return if !(match = browse_id.try &.match(PLAYLIST_BROWSE_ID))

    thumbnails = renderer.dig?("thumbnailRenderer", "musicThumbnailRenderer", "thumbnail", "thumbnails").try &.as_a?

    {
      type:              "playlist",
      title:             text(renderer["title"]?),
      playlistId:        match[1],
      subtitle:          text(renderer["subtitle"]?),
      playlistThumbnail: thumbnails.try &.last?.try &.["url"]?.try &.as_s?,
    }
  end

  private def shelves(page : Hash(String, JSON::Any)) : Array(JSON::Any)
    sections = page["contents"]?.try &.dig?(
      "singleColumnBrowseResultsRenderer", "tabs", 0, "tabRenderer", "content", "sectionListRenderer", "contents"
    ).try &.as_a?

    (sections || [] of JSON::Any).compact_map do |section|
      section["musicCarouselShelfRenderer"]? || section["gridRenderer"]?
    end
  end

  private def shelf_items(shelf : JSON::Any) : Array(JSON::Any)
    (shelf["contents"]? || shelf["items"]?).try(&.as_a?) || [] of JSON::Any
  end

  private def shelf_title(shelf : JSON::Any) : String
    header = shelf["header"]?
    title = header.try &.dig?("musicCarouselShelfBasicHeaderRenderer", "title")
    title ||= header.try &.dig?("gridHeaderRenderer", "title")
    text(title)
  end

  private def text(node : JSON::Any?) : String
    node.try(&.["runs"]?).try(&.as_a?).try(&.join { |run| run["text"]?.try(&.as_s?) || "" }) || ""
  end
end
