require "kemal"
require "openssl/hmac"
require "pg"
require "protodec/utils"
require "sqlite3"
require "redis"
require "yaml"
require "../src/invidious/database/*"
require "../src/invidious/http_server/*"
require "../src/invidious/jobs/*"
require "../src/invidious/yt_backend/*"
require "../src/invidious/frontend/*"
require "../src/invidious/routes/**"
require "../src/invidious/config"
require "../src/invidious/jobs"
require "../src/invidious/jsonify/**"
require "../src/invidious/user/*"
require "../src/invidious/comments/*"
require "../src/invidious/feeds/*"
require "../src/invidious/helpers/*"
require "../src/invidious/channels/*"
require "../src/invidious/videos/caption"
require "../src/invidious/videos/*"
require "../src/invidious/playlists/*"
require "../src/invidious/search/*"
require "spectator"

CONFIG = Config.from_yaml(File.open("config/config.example.yml"))

Spectator.configure do |config|
  config.fail_blank
  config.randomize
end
