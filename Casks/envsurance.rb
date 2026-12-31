# Casks/envsurance.rb (homebrew-tap)
# Written by scripts/bump.sh from templates/envsurance.rb.in for Envsurance 0.9.0.
# Change the template, never this file.
cask "envsurance" do
  version "0.9.0"
  sha256 "d840b37fbd00523cbae05150c00090981b5f5e4aa74c55460b453fb4e6fcb9cb"

  url "https://github.com/envsurance/envsurance/releases/download/v#{version}/Envsurance-#{version}.dmg"
  name "Envsurance"
  desc "Encrypted, dated backups of .env files and keys"
  homepage "https://envsurance.com/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :sequoia

  app "Envsurance.app"

  uninstall quit: "com.envsurance.app"

  zap trash: [
    "~/Library/Application Scripts/com.envsurance.app",
    "~/Library/Containers/com.envsurance.app",
  ]
end
