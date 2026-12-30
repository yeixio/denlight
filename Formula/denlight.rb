# Homebrew formula written by the release workflow from
# packaging/homebrew/denlight.rb.tmpl. Edit the template, not Formula/denlight.rb.
class Denlight < Formula
  desc "Self-hosted media server for movies, TV and music"
  homepage "https://denlight.yeix.io"
  version "0.2.18"
  license "AGPL-3.0-or-later"

  depends_on "ffmpeg"

  on_macos do
    on_arm do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.18/denlight_0.2.18_darwin_arm64.tar.gz"
      sha256 "f7cf754b41cb92e73861b1fc07f9729b20324fbf4aaa081ff320c7487f58cf56"
    end
    on_intel do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.18/denlight_0.2.18_darwin_amd64.tar.gz"
      sha256 "7015ef86cb586ecc74afa86d64d1a7fd84850a58d55ed016435420f2d8911bf1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.18/denlight_0.2.18_linux_arm64.tar.gz"
      sha256 "d23085ec7e028a968f180a7450a674ab77999992f3eeb0677c0118626f46b917"
    end
    on_intel do
      url "https://github.com/yeixio/denlight/releases/download/v0.2.18/denlight_0.2.18_linux_amd64.tar.gz"
      sha256 "549ac06b9fa844b3c259ca72a5ed802fce046d56dc00dabcac9808ccd3643f47"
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
