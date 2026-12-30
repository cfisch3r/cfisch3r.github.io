# Checks a built site for known defects.
#
# Usage: ruby _scripts/check_site.rb SITE_DIR [--only NAME,...] [--baseline DIR]
#
# Prints one line per failure and exits 1 if there are any.
# "compare" runs only when --baseline points to an earlier build.

require 'optparse'
require 'set'
require 'uri'

class SiteCheck
  CHECKS = %w[images lang thirdparty tweets https docs compare].freeze
  OWN_HOST = %r{\Ahttps?://(www\.)?agiledojo\.de(?=/|\z)}
  THIRD_PARTY = /googleapis\.com|gstatic\.com|bootstrapcdn\.com/
  TWEET_POSTS = %w[
    2021-02-18-test-pyramid-vs-testing-trophy
    2021-02-18-test-pyramid-vs-testing-trophy_en
  ].freeze
  # English posts written before "lang" existed. Later posts set it themselves.
  ENGLISH_POSTS = ('2023-03-06'..'2025-10-29')
  ENGLISH_POST_COUNT = 13

  def initialize(site, baseline)
    @site = site
    @baseline = baseline
    @failures = []
  end

  def run(names)
    names.each { |name| send("check_#{name}") }
    @failures.uniq
  end

  private

  def fail_check(name, message)
    @failures << "#{name}: #{message}"
  end

  def read(root, path)
    File.read(File.join(root, path), encoding: 'UTF-8').scrub
  end

  # Listing files instead of asking File.exist? keeps the comparison
  # case-sensitive on macOS.
  def files(root = @site)
    @files ||= {}
    @files[root] ||= Dir.glob('**/*', File::FNM_DOTMATCH, base: root)
                        .select { |path| File.file?(File.join(root, path)) }
                        .map(&:unicode_normalize).to_set
  end

  def html_files(root = @site)
    files(root).select { |path| path.end_with?('.html') }.sort
  end

  # Path of a URL inside the site, or nil if it points elsewhere.
  def local_path(url, from)
    url = url.strip.sub(OWN_HOST, '')
    return nil if url.empty? || url.match?(%r{\A([a-z][a-z0-9+.-]*:|//|#)}i)

    path = URI::DEFAULT_PARSER.unescape(url.sub(/[?#].*/, '')).force_encoding('UTF-8')
    base = path.start_with?('/') ? '/' : File.join('/', File.dirname(from))
    File.expand_path(path, base).delete_prefix('/').unicode_normalize
  end

  def check_images
    html_files.each do |page|
      html = read(@site, page)
      urls = html.scan(/<img\b[^>]*?\ssrc=["']([^"']*)["']/im) +
             html.scan(/<meta property="og:image" content="([^"]*)"/i) +
             html.scan(/data-img-src-\d+="([^"]*)"/i)
      urls.flatten.each do |url|
        path = local_path(url, page)
        fail_check('images', "#{page}: #{url} not found") if path && !files.include?(path)
      end
    end
  end

  def check_lang
    html_files.each do |page|
      lang = read(@site, page)[/<html[^>]*\slang="([^"]*)"/i, 1]
      fail_check('lang', "#{page}: invalid code #{lang}") if lang&.include?('_')
    end

    posts = html_files.select { |page| page.match?(%r{\A\d{4}-\d\d-\d\d-[^/]+/index\.html\z}) }
    english = posts.select { |page| ENGLISH_POSTS.cover?(page[0, 10]) }
    unless english.size == ENGLISH_POST_COUNT
      fail_check('lang', "expected #{ENGLISH_POST_COUNT} English posts, found #{english.size}")
    end
    english.each do |page|
      fail_check('lang', "#{page}: not marked as English") unless read(@site, page).match?(/<html lang="en"/)
    end
  end

  def check_thirdparty
    html_files.each do |page|
      tags = read(@site, page).scan(/<(?:link|script|img|iframe)\b[^>]*>/im)
      tags.grep(THIRD_PARTY).each { |tag| fail_check('thirdparty', "#{page}: #{tag}") }
      tags.grep(/rel=["']?stylesheet/i).each do |tag|
        path = local_path(tag[/href=["']([^"']*)["']/i, 1].to_s, page)
        check_stylesheet(path) if path
      end
    end
  end

  def check_stylesheet(path)
    @checked_stylesheets ||= Set.new
    return if !files.include?(path) || !@checked_stylesheets.add?(path)

    css = read(@site, path).gsub(%r{/\*.*?\*/}m, '')
    css.scan(/@import[^;]*;|url\([^)]*\)/i).each do |reference|
      fail_check('thirdparty', "#{path}: #{reference}") if reference.match?(THIRD_PARTY)
    end
    css.scan(/@import\s+(?:url\()?["']?([^"');]+)/i).flatten.each do |url|
      import = local_path(url, path)
      check_stylesheet(import) if import
    end
  end

  def check_tweets
    TWEET_POSTS.each do |post|
      html = read(@site, "#{post}/index.html")
      count = html.scan('<blockquote class="twitter-tweet"').size
      fail_check('tweets', "#{post}: #{count} of 2 tweets") unless count == 2
      fail_check('tweets', "#{post}: contains an error message") if html.include?('error fetching URL')
    end
  end

  def check_https
    (html_files + ['feed.xml']).each do |page|
      content = read(@site, page).gsub(%r{<guid.*?</guid>}m, '')
      fail_check('https', "#{page}: links to http://agiledojo.de") if content.include?('http://agiledojo.de')
    end
    fail_check('https', '.htaccess is missing') unless files.include?('.htaccess')
  end

  def check_docs
    fail_check('docs', 'docs/ is published') if Dir.exist?(File.join(@site, 'docs'))
  end

  def check_compare
    return unless @baseline

    compare('page', html_files(@baseline), html_files)
    compare('homepage post', homepage_posts(@baseline), homepage_posts(@site))
    compare('feed ID', feed_ids(@baseline), feed_ids(@site))
  end

  def compare(label, before, after)
    fail_check('compare', "baseline has no #{label} entries") if before.empty?
    (before - after).each { |item| fail_check('compare', "#{label} missing: #{item}") }
    (after - before).each { |item| fail_check('compare', "#{label} added: #{item}") }
    fail_check('compare', "#{label} order changed") if before != after && before.sort == after.sort
  end

  def homepage_posts(root)
    pages = html_files(root).grep(%r{\Apage\d+/index\.html\z}).sort_by { |page| page[/\d+/].to_i }
    ['index.html', *pages].flat_map do |page|
      read(root, page).scan(/<article class="post-preview">\s*<a href="([^"]*)"/).flatten
    end
  end

  def feed_ids(root)
    read(root, 'feed.xml').scan(%r{<guid[^>]*>(.*?)</guid>}m).flatten
  end
end

names = SiteCheck::CHECKS
baseline = nil
OptionParser.new do |options|
  options.banner = 'Usage: check_site.rb SITE_DIR [--only NAME,...] [--baseline DIR]'
  options.on('--only NAMES', Array) { |list| names = list }
  options.on('--baseline DIR') { |dir| baseline = dir }
end.parse!

site = ARGV.first
abort 'Usage: check_site.rb SITE_DIR [--only NAME,...] [--baseline DIR]' unless site && Dir.exist?(site)
abort "No such baseline: #{baseline}" if baseline && !Dir.exist?(baseline)
unknown = names - SiteCheck::CHECKS
abort "Unknown check: #{unknown.join(', ')}" unless unknown.empty?
abort 'compare needs --baseline DIR' if names == ['compare'] && baseline.nil?

failures = SiteCheck.new(site, baseline).run(names)
puts failures
puts "#{failures.size} failure(s)"
exit(failures.empty? ? 0 : 1)
