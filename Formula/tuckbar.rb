class Tuckbar < Formula
  desc "Hide and group menu bar icons without granting permissions"
  homepage "https://github.com/iiy9/tuckbar"
  url "https://github.com/iiy9/tuckbar/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "e342389b0d86b561e51b5dc67cbee724acaaa13864c8c6b2ebbe063bd5da7c83"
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
