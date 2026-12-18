class Nivovk < Formula
  desc "Vulkan gaming launcher and live control panel for Apple Silicon (Metal 4)"
  homepage "https://github.com/nivogli/nivovk"
  url "https://github.com/nivogli/nivovk/archive/refs/tags/v0.4.5.tar.gz"
  sha256 "2457b141c07e154144f770eb71545862e65e7c376b4dc410cd37a1395732e611"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe # Metal 4
  depends_on "osslsigncode" # signs the DLSS NGX stand-in locally, per Mac

  preserve_rpath # keeps the @rpath install names the runtime libraries were tested with

  # KosmicKrisp Vulkan driver + Open NivoANE runtime, built by scripts/build_runtime.sh.
  resource "runtime" do
    url "https://github.com/nivogli/nivovk/releases/download/v0.4.5/nivovk-runtime-0.4.5.tar.gz"
    sha256 "9c05312d32099b39d11bf62b86d42424eac607f9335f0e89b6e615fdbfb58b92"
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
      and downloads Mach9 Wine (v0.8.0 on macOS 27+, v0.4.0 on macOS 26) from
      Mach9's own GitHub release, checked against a pinned SHA-256.
      `nivovk doctor` shows what was found. If you updated from an older
      version, the launcher offers the new Mach9 Wine.

      Optional add-ons, in the launcher under Settings > Add-ons:

      FSR 4.1.2 (or `nivovk get-fsr4`): prebuilt runtime from omniscale's
      GitHub release. Xcode is no longer needed.

      MAKO FG by Eugenio Segala (or `nivovk get-mako`): 2x/4x frame generation
      for SDR and HDR10, the unmodified Apple Silicon runtime under MAKO FG's
      non-commercial terms (not covered by Apache-2.0). `nivovk remove-mako`
      uninstalls it.

      Apple Game Porting Toolkit 4 (or `nivovk import-gptk4 <dmg>`): imports
      the disk image you downloaded from Apple. Adds D3DMetal 4 and
      CrossArchitecture. NivoVK ships no Apple binaries.
    EOS
  end

  test do
    assert_match "nivovk #{version}", shell_output("#{bin}/nivovk --version")
  end
end
