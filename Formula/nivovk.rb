class Nivovk < Formula
  desc "Vulkan gaming launcher and live control panel for Apple Silicon (Metal 4)"
  homepage "https://github.com/nivogli/nivovk"
  url "https://github.com/nivogli/nivovk/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "93f173442db9db9f26a1a09246b6ec1a9174b493ec3c8fcc1651874da03b5123"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe # Metal 4
  depends_on "osslsigncode" # signs the DLSS NGX stand-in locally, per Mac

  preserve_rpath # keeps the @rpath install names the runtime libraries were tested with

  # KosmicKrisp Vulkan driver + Open NivoANE runtime, built by scripts/build_runtime.sh.
  resource "runtime" do
    url "https://github.com/nivogli/nivovk/releases/download/v0.2.0/nivovk-runtime-0.2.0.tar.gz"
    sha256 "937381e2dc3f2c7327800496302da8d2f1c1294e13b045a624ab5583dcc763a9"
  end

  resource "open-nivoane-v1" do
    url "https://github.com/nivogli/nivovk/releases/download/v0.1.0/open-nivoane-v1.0.tar.gz"
    sha256 "15893ee2baae0b826e5775215e056ba82f8647a0a3d08c679e791f8b0a15def9"
  end

  def install
    system "make", "PREFIX=#{prefix}", "install"

    # v0.1.0's prebuilt Vulkan layer has a bare install name and no header padding, so Homebrew
    # cannot rewrite it to an opt path. An @rpath ID fits, and preserve_rpath keeps it.
    layer = share/"nivovk/dlss/nvlayer/libVkLayer_enshrouded_nvidia_id.dylib"
    MachO::Tools.change_dylib_id(layer.to_s, "@rpath/#{layer.basename}")
    system "codesign", "--force", "--sign", "-", layer

    (share/"nivovk/runtime").install resource("runtime")
    (share/"nivovk/models/open-nivoane-v1").install resource("open-nivoane-v1")
  end

  def caveats
    <<~EOS
      Run `nivovk setup` once. It creates ~/Library/Application Support/NivoVK
      and downloads Mach9 Wine v0.4.0 (about 130 MB) from Mach9's own GitHub
      release, checked against a pinned SHA-256. `nivovk doctor` shows what
      was found.

      Optional: MAKO FG by Eugenio Segala (2x/4x SDR & HDR10 frame generation).
      Click "Get MAKO…" in the launcher or run `nivovk get-mako` to download
      the unmodified Apple Silicon runtime under MAKO FG's non-commercial terms
      (not covered by Apache-2.0). Run `nivovk remove-mako` to uninstall it.

      Optional: FSR 4.1.2. Click "Get FSR 4…" in the launcher or run
      `nivovk get-fsr4`. Its kernels are built on your Mac, which needs Xcode
      (not just the Command Line Tools) plus its Metal Toolchain:
        xcodebuild -downloadComponent MetalToolchain
      Xcode also provides the Python 3 that FSR 4 uses.
    EOS
  end

  test do
    assert_match "nivovk 0.2.0", shell_output("#{bin}/nivovk --version")
  end
end
