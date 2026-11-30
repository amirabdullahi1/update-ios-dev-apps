class UpdateIosDevApps < Formula
  desc "Keep iOS apps sideloaded with a free Apple ID from expiring after 7 days"
  homepage "https://github.com/amirabdullahi1/update-ios-dev-apps"
  url "https://github.com/amirabdullahi1/update-ios-dev-apps/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "REPLACE_WITH_RELEASE_SHA256"
  license "MIT"
  head "https://github.com/amirabdullahi1/update-ios-dev-apps.git", branch: "main"

  depends_on :macos

  def install
    bin.install "bin/update-ios-dev-apps"
    (share/"update-ios-dev-apps").install Dir["share/update-ios-dev-apps/*"]
  end

  def caveats
    <<~EOS
      Finish setting up (pick your projects folder, team and iPhone, and start the
      background job) with:
        update-ios-dev-apps setup
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/update-ios-dev-apps version")
  end
end
