class Tuckbar < Formula
  desc "Hide menu bar icons on macOS 27 without granting permissions"
  homepage "https://github.com/iiy9/tuckbar"
  url "https://github.com/iiy9/tuckbar/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "e0a5f908c5ce4de92c5a9535776d5b1c7c90fc893c72f671245cd1400b61de46"
  license "MIT"

  depends_on arch: :arm64
  depends_on :macos

  def install
    system "./build.sh"
    prefix.install "build/Tuckbar.app"
    inreplace "tuckbar", "@APP@", opt_prefix/"Tuckbar.app"
    bin.install "tuckbar"
  end

  def caveats
    <<~EOS
      To put Tuckbar in /Applications and open it, run:
        tuckbar
      Run it again after each upgrade.
    EOS
  end

  test do
    assert_match "Usage", shell_output("#{bin}/tuckbar help 2>&1", 1)
  end
end
