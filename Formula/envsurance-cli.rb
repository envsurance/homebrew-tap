# Formula/envsurance-cli.rb (homebrew-tap)
# Written by scripts/bump.sh from templates/envsurance-cli.rb.in for Envsurance 0.9.0.
# Change the template, never this file.
class EnvsuranceCli < Formula
  include Language::Python::Shebang

  desc "Encrypted, dated backups of .env files and keys"
  homepage "https://envsurance.com/"
  url "https://github.com/envsurance/envsurance/releases/download/v0.9.0/envsurance.py"
  sha256 "8ed9a4ef4864425a062321ab2678d6a0a21008984e0265ad432857efb2155023"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "age"
  depends_on "python@3.15"

  def install
    bin.install "envsurance.py" => "envsurance"
    rewrite_shebang detected_python_shebang, bin/"envsurance"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/envsurance --version")

    identity = shell_output("#{formula_opt_bin("age")}/age-keygen -pq 2>/dev/null")
    recipient = identity[/^# public key: (age1pq1\S+)$/, 1]
    refute_nil recipient

    (testpath/"project/.env").write "TOKEN=brew-test\n"
    (testpath/"backups").mkpath
    system bin/"envsurance", "backup", "--folder", testpath/"project", "--to", testpath/"backups",
           "--recipient", recipient, "--computer", "test", "--quiet"
    snapshot = Dir[testpath/"backups/Envsurance/test/env-*.tar.gz.age"].first
    refute_nil snapshot

    (testpath/"restored").mkpath
    pipe_output("#{bin}/envsurance restore #{snapshot} --to #{testpath}/restored", identity, 0)
    restored = Dir.glob("#{testpath}/restored/**/.env", File::FNM_DOTMATCH)
    assert_equal ["TOKEN=brew-test\n"], restored.map { |path| File.read(path) }
  end
end
