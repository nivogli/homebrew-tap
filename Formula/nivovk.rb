class Nivovk < Formula
  desc "Launcher and live control panel for Windows games on Apple Silicon (Metal 4)"
  homepage "https://github.com/nivogli/nivovk"
  url "https://github.com/nivogli/nivovk/archive/refs/tags/v0.5.7.tar.gz"
  sha256 "1b729fa9e365deeca32ce3e4ad94ec52b8c659f94dc9a39700fdf0c9ccee117a"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe # Metal 4
  depends_on "osslsigncode" # signs the DLSS NGX stand-in locally, per Mac

  preserve_rpath # keeps the @rpath install names the runtime libraries were tested with

  # KosmicKrisp Vulkan driver + Open NivoANE runtime + Wine parts, built by scripts/build_runtime.sh.
  resource "runtime" do
    url "https://github.com/nivogli/nivovk/releases/download/v0.5.7/nivovk-runtime-0.5.7.tar.gz"
    sha256 "ab88b5b2fa7795e40623aa1c1ee1e5ad70c008f57e696c24b5216ba0ed5f68d7"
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
      Run `nivovk` (or `nivovk setup` in Terminal) once. It creates
      ~/Library/Application Support/NivoVK and downloads Mach9 Wine (v0.8.0
      on macOS 27+, v0.4.0 on macOS 26) from Mach9's own GitHub release,
      checked against a pinned SHA-256. `nivovk doctor` shows what was found.

      Optional add-ons, in the launcher under Settings > Add-ons:

      FSR 4 (or `nivovk get-fsr4`): four live-switchable models from
      OmniScale 5.1.3 (Lite/Full + Reduced Grid). Xcode is not needed.

      MAKO FG by Eugenio Segala (or `nivovk get-mako`): 2x/4x frame generation
      for SDR and HDR10, the unmodified Apple Silicon runtime under MAKO FG's
      non-commercial terms (not covered by Apache-2.0). `nivovk remove-mako`
      uninstalls it.

      Apple Game Porting Toolkit 4 (or `nivovk get-gptk4` / `import-gptk4`):
      1-click download (after accepting Apple's licence) or local DMG import.
      Adds D3DMetal 4 and CrossArchitecture. NivoVK ships no Apple binaries.

      Wine Mono (.NET, or `nivovk get-mono`): installed automatically when
      needed by Epic Games or Windows installers.
    EOS
  end

  test do
    assert_match "nivovk #{version}", shell_output("#{bin}/nivovk --version")
  end
end
