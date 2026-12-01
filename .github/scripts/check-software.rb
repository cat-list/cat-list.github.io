#!/usr/bin/env ruby
# Checks the front matter of software entries in _software/.
#
# Usage:
#   ruby .github/scripts/check-software.rb                 # check every entry
#   ruby .github/scripts/check-software.rb FILE...         # check the given files
#   ruby .github/scripts/check-software.rb --base SHA      # check entries added or changed since SHA
#
# Errors (exit code 1): things that break the page or the tag filter.
# Warnings: things a reviewer should look at, such as tags that don't exist yet.
# On GitHub Actions, problems are shown as annotations on the PR's files and in the job summary.

require "yaml"
require "date"

KNOWN_PREFIXES = %w[lang type complex repr vis dist feat custom stats].freeze
TAG_FORMAT = %r{\A[a-z]+/[A-Za-z0-9][A-Za-z0-9+.\-]*\z}
ALL_TAGS_FILE = "metadata/all-tags.txt"

def changed_files(base)
  out = IO.popen(["git", "diff", "--name-only", "-z", "--diff-filter=AMR", base, "HEAD", "--", "_software/"], &:read)
  abort "git diff failed" unless $?.success?
  out.split("\0").select { |f| f.end_with?(".md") }
end

files =
  if ARGV[0] == "--base"
    abort "--base needs a commit" unless ARGV[1]
    changed_files(ARGV[1])
  elsif ARGV.empty?
    Dir["_software/*.md"].sort
  else
    ARGV
  end

known_tags = File.exist?(ALL_TAGS_FILE) ? File.readlines(ALL_TAGS_FILE, chomp: true).reject(&:empty?) : []

problems = [] # [level, file, message]
error = ->(file, msg) { problems << [:error, file, msg] }
warning = ->(file, msg) { problems << [:warning, file, msg] }

files.each do |file|
  text = File.read(file, encoding: "UTF-8")
  match = text.match(/\A---\s*\n(.*?)\n---\s*(?:\n|\z)(.*)\z/m)
  unless match
    error.(file, "No front matter found: the file must start with a `---` line and the front matter must end with another `---` line.")
    next
  end
  body = match[2]

  begin
    data = YAML.safe_load(match[1], permitted_classes: [Date]) || {}
  rescue Psych::Exception => e
    error.(file, "Front matter is not valid YAML: #{e.message}")
    next
  end
  unless data.is_a?(Hash)
    error.(file, "Front matter must be a set of `key: value` fields.")
    next
  end

  %w[name title].each do |key|
    value = data[key]
    error.(file, "`#{key}` is missing or empty.") if value.nil? || value.to_s.strip.empty?
  end

  tags = data["tags"]
  if !tags.is_a?(Array) || tags.empty?
    error.(file, "`tags` must be a list with at least one tag.")
  else
    tags.each do |tag|
      unless tag.is_a?(String)
        error.(file, "Tag `#{tag.inspect}` is not text.")
        next
      end
      prefix = tag.split("/").first
      if !TAG_FORMAT.match?(tag)
        error.(file, "Tag `#{tag}` should look like `category/name` with no spaces.")
      elsif !KNOWN_PREFIXES.include?(prefix)
        error.(file, "Tag `#{tag}` has unknown category `#{prefix}`. Known categories: #{KNOWN_PREFIXES.join(', ')}.")
      elsif !known_tags.empty? && !known_tags.include?(tag)
        warning.(file, "Tag `#{tag}` is new: no other entry uses it yet. Check that an existing tag doesn't already cover it.")
      end
    end
    tags.select { |t| tags.count(t) > 1 }.uniq.each do |tag|
      warning.(file, "Tag `#{tag}` is listed more than once.")
    end
  end

  links = data["links"]
  if links.nil? || links == []
    warning.(file, "No `links`: the page will have no Repository/Docs buttons.")
  elsif !links.is_a?(Array)
    error.(file, "`links` must be a list of entries with `name` and `url`.")
  else
    links.each_with_index do |link, i|
      unless link.is_a?(Hash) && link["name"].to_s.strip != "" && link["url"].to_s.strip != ""
        error.(file, "Link #{i + 1} needs both a `name` and a `url`.")
        next
      end
      url = link["url"].to_s
      unless url.match?(%r{\Ahttps?://\S+\z}) || url.start_with?("/")
        error.(file, "Link `#{link['name']}` has URL `#{url}`, which should start with https:// (or / for a page on this site).")
      end
    end
  end

  warning.(file, "No description below the front matter: the page will show a \"Sorry!\" placeholder.") if body.strip.empty?
end

errors = problems.count { |p| p[0] == :error }
warnings = problems.count { |p| p[0] == :warning }

if ENV["GITHUB_ACTIONS"]
  problems.each do |level, file, msg|
    puts "::#{level} file=#{file}::#{msg.gsub('%', '%25').gsub("\n", '%0A')}"
  end
end

summary = []
if files.empty?
  summary << "No software entries were added or changed."
else
  summary << "Checked #{files.size} software #{files.size == 1 ? 'entry' : 'entries'}: #{errors} error(s), #{warnings} warning(s)."
  summary << ""
  files.each { |f| summary << "- `#{f}`" }
  unless problems.empty?
    summary << ""
    summary << "| | File | Problem |"
    summary << "|---|---|---|"
    problems.each do |level, file, msg|
      summary << "| #{level == :error ? '❌' : '⚠️'} | `#{file}` | #{msg.gsub('|', '\\|')} |"
    end
  end
end
puts summary
File.write(ENV["GITHUB_STEP_SUMMARY"], summary.join("\n") + "\n", mode: "a") if ENV["GITHUB_STEP_SUMMARY"]

exit(errors.zero? ? 0 : 1)
