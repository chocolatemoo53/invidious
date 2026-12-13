{% skip_file if flag?(:api_only) %}

module Invidious::Routes::BackendSwitcher
  extend self

  COMPANION_ID_SWITCHER_QUERY_PARAM = "companion_id"
  SABR_SWITCHER_QUERY_PARAM         = "external_videoplayback_proxy_id"

  def switch_companion(env)
    referer = get_referer(env, unroll: false)
    companion_id = env.params.query[COMPANION_ID_SWITCHER_QUERY_PARAM]?.try &.to_i
    preferences = env.get("preferences").as(Preferences)
    user = env.get? "user"

    if companion_id.nil?
      return Errors.error_template(400, "Companion ID is required")
    end

    if user
      user = user.as(User)
      user.preferences.current_companion = companion_id
      Invidious::Database::Users.update_preferences(user)
    else
      preferences.current_companion = companion_id
      env.response.cookies["PREFS"] = Invidious::User::Cookies.prefs(env.request.headers["Host"], preferences)
    end

    env.redirect referer
  end

  def switch_sabr_proxy(env)
    referer = get_referer(env, unroll: false)
    current_sabr_external_videoplayback_proxy = env.params.query[SABR_SWITCHER_QUERY_PARAM]?.try &.to_i
    preferences = env.get("preferences").as(Preferences)
    user = env.get? "user"

    if current_sabr_external_videoplayback_proxy.nil?
      return Errors.error_template(400, "SABR External Video Playback ID is required")
    end

    if user
      user = user.as(User)
      user.preferences.current_sabr_external_video_playback_proxy = current_sabr_external_videoplayback_proxy
      Invidious::Database::Users.update_preferences(user)
    else
      preferences.current_sabr_external_video_playback_proxy = current_sabr_external_videoplayback_proxy
      env.response.cookies["PREFS"] = Invidious::User::Cookies.prefs(env.request.headers["Host"], preferences)
    end

    env.redirect referer
  end
end
