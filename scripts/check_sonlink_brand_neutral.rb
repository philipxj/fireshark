#!/usr/bin/env ruby
# frozen_string_literal: true

require "pathname"

root = Pathname.new(__dir__).join("..").expand_path
landing = root.join("apps/sonlink/index.html").read
home = root.join("index.html").read
supermote = root.join("apps/supermote/index.html").read
guide_path = root.join("apps/sonlink/use-phone-as-tv-remote/index.html")
privacy_policy = root.join("legal/privacy-policy.html").read

errors = []

unless guide_path.exist?
  errors << "missing manufacturer-neutral TV remote guide"
end

allowed_identifiers = [
  "sony_remote_icon.png",
  "sony-tv-remote-bravia-tv/id6474549094",
  "com.firesharkhk.sony.bravia.tv.remote"
]

sanitize = lambda do |content|
  allowed_identifiers.reduce(content) { |text, identifier| text.gsub(identifier, "ALLOWED_INTERNAL_IDENTIFIER") }
end

sonlink_card = home[/<!-- App 1: SonLink TV Remote -->(.*?)<!-- App 2:/m, 1]
errors << "cannot locate SonLink home-page card" unless sonlink_card

public_pages = {
  "SonLink landing page" => landing,
  "Fireshark home page" => home,
  "SuperMote landing page" => supermote
}
public_pages["TV remote guide"] = guide_path.read if guide_path.exist?

brand = /\b(?:Sony|BRAVIA)\b/i
trademark_notice = /Sony and BRAVIA are trademarks|All trademarks are the property of their respective owners/

public_pages.each do |label, content|
  checked = sanitize.call(content)
  # Manufacturer brands may appear only as factual compatibility statements,
  # never in app names, page titles, social titles or the H1.
  headline_parts = checked.scan(%r{<title>(.*?)</title>|<h1[^>]*>(.*?)</h1>|property="og:title" content="([^"]*)"|name="twitter:title" content="([^"]*)"|"name":\s*"([^"]*)"}m).flatten.compact
  errors << "#{label} uses a manufacturer brand in a title, H1 or app name" if headline_parts.any? { |part| part.match?(brand) }
  errors << "#{label} mentions a manufacturer brand without a trademark notice" if checked.match?(brand) && !checked.match?(trademark_notice)
  errors << "#{label} contains an inaccurate no-ads/no-tracking claim" if checked.match?(/\bno\s+(?:ads|tracking)\b/i)
end

if sonlink_card
  errors << "SonLink home-page card title must not contain a manufacturer brand" if sonlink_card[%r{<h3>(.*?)</h3>}m, 1].to_s.match?(brand)
  errors << "SonLink home-page card must say it supports Sony BRAVIA TVs only" unless sonlink_card.include?("Sony BRAVIA TVs only")
end
errors << "SonLink landing page must say other TV brands are not supported" unless landing.include?("Other TV brands are not supported")

required_landing_copy = [
  "SonLink: Wi-Fi TV Remote",
  "Advertising partners may process device and usage data",
  "not affiliated with, endorsed by, or sponsored by any television manufacturer"
]
required_landing_copy.each do |copy|
  errors << "landing page is missing required copy: #{copy}" unless landing.include?(copy)
end

required_privacy_copy = [
  "App Tracking Transparency",
  "Firebase Analytics",
  "Firebase Crashlytics",
  "Meta Audience Network",
  "Unity Ads",
  "consent choices"
]
required_privacy_copy.each do |copy|
  errors << "privacy policy is missing required disclosure: #{copy}" unless privacy_policy.include?(copy)
end

if errors.any?
  warn errors.map { |error| "- #{error}" }.join("\n")
  exit 1
end

puts "Public web copy keeps titles brand-neutral, states SonLink compatibility, and is privacy-accurate."
