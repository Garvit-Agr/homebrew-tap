class Fileops < Formula
  desc "Private, offline file converter for macOS: drag a file, tap a key, pick a format"
  homepage "https://github.com/Garvit-Agr/fileops"
  url "https://github.com/Garvit-Agr/fileops/archive/refs/tags/v0.1.1.tar.gz"
  version "0.1.1"
  sha256 "d442810fd6ce4682e27b1ba1d29115e8658748a768de70d571084038d6c258eb"
  license "MIT"

  depends_on "pkgconf" => :build
  depends_on arch: :arm64
  depends_on macos: :ventura

  # Sources of the audio/video helper (a minimal, LGPL-only FFmpeg build and its codec libraries).
  resource "libogg" do
    url "https://downloads.xiph.org/releases/ogg/libogg-1.3.6.tar.gz"
    sha256 "83e6704730683d004d20e21b8f7f55dcb3383cdf84c0daedf30bde175f774638"
  end

  resource "libvorbis" do
    url "https://downloads.xiph.org/releases/vorbis/libvorbis-1.3.7.tar.gz"
    sha256 "0e982409a9c3fc82ee06e08205b1355e5c6aa4c36bca58146ef399621b0ce5ab"
  end

  resource "opus" do
    url "https://downloads.xiph.org/releases/opus/opus-1.6.1.tar.gz"
    sha256 "6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1"
  end

  resource "lame" do
    url "https://downloads.sourceforge.net/project/lame/lame/3.100/lame-3.100.tar.gz"
    sha256 "ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e"
  end

  resource "libwebp" do
    url "https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-1.5.0.tar.gz"
    sha256 "7d6fab70cf844bf6769077bd5d7a74893f8ffd4dfb42861745750c63c2a5c92c"
  end

  resource "libvpx" do
    url "https://github.com/webmproject/libvpx/archive/refs/tags/v1.15.0.tar.gz"
    sha256 "e935eded7d81631a538bfae703fd1e293aad1c7fd3407ba00440c95105d2011e"
  end

  resource "ffmpeg" do
    url "https://ffmpeg.org/releases/ffmpeg-7.1.1.tar.gz"
    sha256 "9a6e57a446b671012612aaeb9df5126794d5ac8f2015ca220934f99a6a4e0601"
  end

  def install
    # Hand the checksummed tarballs to the build script, so the build itself never goes online.
    sources = buildpath/"vendor-sources"
    sources.mkpath
    resources.each { |r| cp r.cached_download, sources/File.basename(r.url) }
    ENV["VENDOR_SOURCES"] = sources.to_s
    # libvpx and FFmpeg compile some files for newer Apple-silicon instructions (-march=...+i8mm) and
    # pick the right code at run time; Homebrew's compiler wrapper would otherwise drop those flags.
    ENV.permit_arch_flags
    ENV.runtime_cpu_detection
    ENV["FILEOPS_HOMEBREW"] = "1" # Homebrew handles updates: the app is built without its updater

    system "scripts/build_vendor.sh"
    system "scripts/bundle.sh"
    prefix.install "build/FileOps.app"

    (bin/"fileops").write <<~SH
      #!/bin/sh
      # Opens FileOps (it lives in the menu bar).
      exec open "#{opt_prefix}/FileOps.app" "$@"
    SH
  end

  def caveats
    <<~EOS
      FileOps runs in the menu bar. Start it with:
        fileops

      To also find it in Spotlight and /Applications:
        ln -sfn "#{opt_prefix}/FileOps.app" /Applications/FileOps.app

      Update it with:
        brew upgrade fileops
    EOS
  end

  test do
    app = prefix/"FileOps.app"
    assert_predicate app/"Contents/MacOS/FileOps", :executable?
    assert_predicate app/"Contents/Helpers/ffmpeg", :executable?
    system "codesign", "--verify", "--strict", app
  end
end
