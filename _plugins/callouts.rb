# frozen_string_literal: true

# Turn Obsidian callouts into collapsible <details> blocks:
#
#   > [!details]- Title          <details data-callout="details">
#   > body                  →     <summary>Title</summary>
#                                 …body…
#                                 </details>
#
# "-" renders collapsed, "+" or no sign renders open. A missing title falls back
# to the callout type. Runs on the markdown source, so body and title are still
# rendered by kramdown; fenced code blocks are left alone.
module Callouts
  HEADER = /\A[ ]{0,3}>[ ]?\[!([\w-]+)\]([+-]?)[ \t]*(.*)\z/.freeze
  QUOTED = /\A[ ]{0,3}>/.freeze
  FENCE = /\A[ ]{0,3}(`{3,}|~{3,})/.freeze

  module_function

  def transform(markdown)
    lines = markdown.lines(chomp: true)
    out = []
    fence = nil
    i = 0
    while i < lines.length
      line = lines[i]
      if fence
        fence = nil if line.match?(/\A[ ]{0,3}#{Regexp.escape(fence)}/)
        out << line
      elsif (m = line.match(FENCE))
        fence = m[1]
        out << line
      elsif (m = line.match(HEADER))
        body = []
        i += 1
        while i < lines.length && lines[i].match?(QUOTED)
          body << lines[i].sub(/\A[ ]{0,3}>[ ]?/, "")
          i += 1
        end
        out.concat(render(m[1], m[2], m[3], body))
        next
      else
        out << line
      end
      i += 1
    end
    out.join("\n") + (markdown.end_with?("\n") ? "\n" : "")
  end

  def render(type, fold, title, body)
    title = type.capitalize if title.strip.empty?
    open = fold == "-" ? "" : " open"
    [
      "",
      %(<details data-callout="#{type.downcase}"#{open} markdown="1">),
      %(<summary markdown="span">#{title.strip}</summary>),
      "",
      *body,
      "",
      "</details>",
      ""
    ]
  end
end

%i[documents pages].each do |type|
  Jekyll::Hooks.register type, :pre_render do |doc|
    doc.content = Callouts.transform(doc.content) if doc.extname.downcase == ".md"
  end
end
