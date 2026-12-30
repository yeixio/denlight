# Homebrew formula written by the release workflow from
# packaging/homebrew/denlight.rb.tmpl. Edit the template, not Formula/denlight.rb.
class Denlight < Formula
  desc "Self-hosted media server for movies, TV and music"
  homepage "https://denlight.yeix.io"
  version "0.2.21"
  license "AGPL-3.0-or-later"

  depends_on "ffmpeg"

  on_macos do
    on_arm do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.21/denlight_0.2.21_darwin_arm64.tar.gz"
      sha256 "00f3e937396864ed44c9c2eb8436934fc3c64382b29db09ebc1e4131ff4ad5d2"
    end
    on_intel do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.21/denlight_0.2.21_darwin_amd64.tar.gz"
      sha256 "b04d20bcb927e4d4cf591fc96414e7aff11bf09e04a63a42470860a96138cf58"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.21/denlight_0.2.21_linux_arm64.tar.gz"
      sha256 "cb4e98588e948de6902b5390c224cc7906e8dcff98ecca54d1e6f81a384b0318"
    end
    on_intel do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.21/denlight_0.2.21_linux_amd64.tar.gz"
      sha256 "502741e43293400b330fb094c92f3962374f6a44b170e20811cba11f23d9938d"
    end
  end

  def install
    bin.install "denlight"
  end

  def post_install
    # Before the project was renamed this was the matinee formula: its data
    # and settings move to denlight's places once (the database keeps its
    # matinee.db name, which the server still opens).
    old_data = var/"matinee"
    mv old_data, var/"denlight" if old_data.directory? && !(var/"denlight").exist?
    old_env = etc/"matinee/matinee.env"
    if old_env.exist? && !(etc/"denlight/denlight.env").exist?
      (etc/"denlight").mkpath
      cp old_env, etc/"denlight/denlight.env"
    end
    (var/"denlight").mkpath
    env = etc/"denlight/denlight.env"
    return if env.exist?

    env.dirname.mkpath
    env.write <<~EOS
      # Denlight settings, read by `brew services`. After a change:
      #   brew services restart denlight
      # Every setting is listed at https://github.com/yeixio/denlight#configuration

      # TMDB key for posters and descriptions. How to get one:
      # https://github.com/yeixio/denlight#posters-and-descriptions-tmdb-key
      #DENLIGHT_TMDB_KEY=

      # Listen address.
      #DENLIGHT_ADDR=:7171
    EOS
  end

  service do
    # Reads the settings file, so changing one doesn't mean editing the service.
    env = etc/"denlight/denlight.env"
    run ["/bin/sh", "-c", "set -a; [ -f '#{env}' ] && . '#{env}'; exec '#{opt_bin}/denlight'"]
    environment_variables DENLIGHT_DATA_DIR: var/"denlight", DENLIGHT_MEDIA_ROOT: Dir.home
    keep_alive true
    log_path var/"log/denlight.log"
    error_log_path var/"log/denlight.log"
  end

  def caveats
    <<~EOS
      Updating from matinee? Its service has a new name:
        brew services stop matinee; brew services start denlight

      Start Denlight now and at login:
        brew services start denlight

      Then open http://localhost:7171 to create the admin account and add
      your folders. Settings, such as a TMDB key for posters, go in
        #{etc}/denlight/denlight.env
      and data lives in #{var}/denlight.
    EOS
  end

  test do
    port = free_port
    pid = spawn({ "DENLIGHT_DATA_DIR" => testpath.to_s, "DENLIGHT_ADDR" => "127.0.0.1:#{port}" }, bin/"denlight")
    sleep 3
    assert_match "ok", shell_output("curl -fsS http://127.0.0.1:#{port}/healthz")
  ensure
    Process.kill("TERM", pid)
  end
end
