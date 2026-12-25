class Tuckbar < Formula
  desc "Hide menu bar icons on macOS 27 without granting permissions"
  homepage "https://github.com/iiy9/tuckbar"
  url "https://github.com/iiy9/tuckbar/archive/refs/tags/v0.1.1.tar.gz"
  sha256 "be603692a8b6f9251fb3728aae834917f78c44d869ce7235f7564d5d55cd7325"
  license "MIT"

  depends_on arch: :arm64
  depends_on macos: :golden_gate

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
