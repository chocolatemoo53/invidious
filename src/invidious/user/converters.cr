module Invidious::User::Converters
  extend self

  THEMES = {
    ""              => "gray",
    "dark"          => "black",
    "light"         => "white",
    "high-contrast" => "high_contrast",
    "red"           => "red",
    "yellow"        => "yellow",
    "green"         => "green",
    "blue"          => "blue",
    "pink"          => "pink",
    "brown"         => "brown",
    "cream"         => "cream",
  }

  def theme_class(theme)
    case theme
    when "dark", "light"
      "#{theme}-theme"
    when "cream"
      "light-theme colored-theme cream-theme"
    when .in?(THEMES.keys.reject(&.empty?))
      "dark-theme colored-theme #{theme}-theme"
    else
      "no-theme"
    end
  end

  def convert_theme(theme)
    case theme
    when "true"
      "dark"
    when "false"
      "light"
    else
      theme.presence if THEMES.has_key?(theme)
    end
  end
end
