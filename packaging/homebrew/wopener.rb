# Homebrew cask for Wopener.
#
# This file is the TEMPLATE. The live copy lives in the tap repo at
# xkaper001/homebrew-tap -> Casks/wopener.rb, and is auto-updated by the
# .github/workflows/brew-bump.yml workflow (it rewrites the version + sha256).
#
# First-time setup: create the xkaper001/homebrew-tap repo, copy this file to
# Casks/wopener.rb, then users install with:
#   brew install --cask xkaper001/tap/wopener
cask "wopener" do
  version "1.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/xkaper001/wopener/releases/download/v#{version}/Wopener-#{version}.dmg"
  name "Wopener"
  desc "Default-browser interceptor with a Liquid Glass picker"
  homepage "https://github.com/xkaper001/wopener"

  depends_on macos: ">= :tahoe" # macOS 26+

  app "Wopener.app"

  zap trash: [
    "~/Library/Preferences/dev.xkaper.Wopener.plist",
    "~/Library/Caches/dev.xkaper.Wopener",
  ]
end
