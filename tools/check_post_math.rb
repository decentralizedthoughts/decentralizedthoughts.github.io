#!/usr/bin/env ruby
require 'cgi'
require 'kramdown'
require 'kramdown-parser-gfm'

INLINE_MATH = /(?<![\\$])\$(?!\$)([^$\n]+)(?<!\\)\$(?!\$)/
CODE_HTML = %r{<(pre|code)\b[^>]*>.*?</\1>}mi

def formulas(html)
  html.gsub(CODE_HTML, '').scan(INLINE_MATH).flatten.map { |tex| CGI.unescapeHTML(tex) }
end

def render(markdown)
  Kramdown::Document.new(markdown, input: 'GFM').to_html
end

failed = false
ARGV.each do |path|
  body = File.read(path).split(/^---\s*$\n?/, 3).last
  expected_tex = []
  protected_body = body.gsub(INLINE_MATH) do
    tex = Regexp.last_match(1)
    expected_tex << CGI.unescapeHTML(tex.gsub(/\\([_*])/, '\\1'))
    "POSTMATHCHECKPLACEHOLDER#{expected_tex.length}END"
  end
  expected_html = render(protected_body).gsub(/POSTMATHCHECKPLACEHOLDER(\d+)END/) do
    "$#{CGI.escapeHTML(expected_tex.fetch(Regexp.last_match(1).to_i - 1))}$"
  end

  expected = formulas(expected_html)
  actual = formulas(render(body))
  next if actual == expected

  index = expected.zip(actual).index { |wanted, rendered| wanted != rendered } || expected.length
  warn "#{path}: Markdown changed inline math"
  warn "  Expected: #{expected[index].inspect}"
  warn "  Rendered: #{actual[index].inspect}"
  failed = true
end

exit 1 if failed
puts "OK: inline math survived Markdown conversion in #{ARGV.length} post(s)"
