class Nivovk < Formula
  desc "Vulkan gaming launcher and live control panel for Apple Silicon (Metal 4)"
  homepage "https://github.com/nivogli/nivovk"
  url "https://github.com/nivogli/nivovk/archive/refs/tags/v0.3.1.tar.gz"
  sha256 "224ce58429063044506e9f67ce7656fa10509085db98f66ebfbbc13084a20a9d"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe # Metal 4
  depends_on "osslsigncode" # signs the DLSS NGX stand-in locally, per Mac

  preserve_rpath # keeps the @rpath install names the runtime libraries were tested with

  # KosmicKrisp Vulkan driver + Open NivoANE runtime, built by scripts/build_runtime.sh.
  resource "runtime" do
    url "https://github.com/nivogli/nivovk/releases/download/v0.3.0/nivovk-runtime-0.3.0.tar.gz"
    sha256 "c875b0ab268d01af39243a977852f6027c3f94f1f43e91a69315a0bf98e0e07f"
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
      and downloads Mach9 Wine (v0.7.0 on macOS 27+, v0.4.0 on macOS 26) from
      Mach9's own GitHub release, checked against a pinned SHA-256.
      `nivovk doctor` shows what was found.

      Optional: Apple GPTK 4 (BYO DMG). Click "GPTK 4…" in the launcher or run
      `nivovk import-gptk4 /path/to/Game_Porting_Toolkit_4.0_beta_4.dmg` to
      import your own Apple-downloaded GPTK 4 DMG locally (unlocks D3DMetal 4
      and CrossArchitecture; zero Apple binaries are shipped by NivoVK).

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
    assert_match "nivovk 0.3.1", shell_output("#{bin}/nivovk --version")
  end
end
