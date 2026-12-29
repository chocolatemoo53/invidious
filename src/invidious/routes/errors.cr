module Invidious::Routes::ErrorRoutes
  def self.error_404(env)
    # Workaround for #3117
    if HOST_URL.empty? && env.request.path.starts_with?("/v1/storyboards/sb")
      return env.redirect "#{env.request.path[15..]}?#{env.params.query}"
    end

    if md = env.request.path.match(/^\/(?<id>[a-zA-Z0-9_-]{11}|\w+)$/)
      item = md["id"]

      if item.size == 11 && get_ytimg_pool("i").client(&.head("/vi/#{item}/mqdefault.jpg")).status_code == 200
        query = env.request.query
        env.response.headers["Location"] = "/watch?v=#{item}#{"&#{query}" if query && !query.empty?}"
        haltf env, status_code: 302
      end

      begin
        browse_id = YoutubeAPI.resolve_url("https://www.youtube.com/#{item}")["endpoint"]["browseEndpoint"]["browseId"].as_s
        if browse_id.starts_with?("UC")
          env.response.headers["Location"] = "/channel/#{browse_id}"
          haltf env, status_code: 302
        end
      rescue InfoException | KeyError
      end
    end

    env.response.headers["Location"] = "/"
    haltf env, status_code: 302
  end
end
