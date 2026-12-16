# frozen_string_literal: true

require_relative "../test_helper"

begin
  verbose, $VERBOSE = $VERBOSE, nil
  require "parser/ruby33"
rescue LoadError
  # In CRuby's CI, we're not going to test against the parser gem because we
  # don't want to have to install it. So in this case we'll just skip this test.
  return
ensure
  $VERBOSE = verbose
end

# First, opt in to every AST feature.
Parser::Builders::Default.modernize
Prism::Translation::Parser::Builder.modernize

# The parser gem rejects some strings that would most likely lead to errors
# in consumers due to encoding problems. RuboCop however monkey-patches this
# method out in order to accept such code.
# https://github.com/whitequark/parser/blob/v3.3.6.0/lib/parser/builders/default.rb#L2289-L2295
Parser::Builders::Default.prepend(
  Module.new {
    def string_value(token)
      value(token)
    end
  }
)

# Modify the source map == check so that it doesn't check against the node
# itself so we don't get into a recursive loop.
Parser::Source::Map.prepend(
  Module.new {
    def ==(other)
      self.class == other.class &&
        (instance_variables - %i[@node]).map do |ivar|
          instance_variable_get(ivar) == other.instance_variable_get(ivar)
        end.reduce(:&)
    end
  }
)

# Next, ensure that we're comparing the nodes and also comparing the source
# ranges so that we're getting all of the necessary information.
Parser::AST::Node.prepend(
  Module.new {
    def ==(other)
      super && (location == other.location)
    end
  }
)

module Prism
  class ParserTest < TestCase
    # These files contain code with valid syntax that can't be parsed.
    skip_syntax_error = [
      # alias/undef with %s(abc) symbol literal
      "alias.txt",
      "seattlerb/bug_215.txt",

      # %Q with newline delimiter and heredoc interpolation
      "heredoc_percent_q_newline_delimiter.txt",
      "heredoc_percent_newline_delimiter.txt",

      # 1.. && 2
      "ranges.txt",

      # Regex with \c\ escape followed by \r\n
      "regex_escaped_crlf.txt",

      # https://bugs.ruby-lang.org/issues/21168#note-5
      "command_method_call_2.txt",

      # ? followed by a character that is not ASCII and not alphanumeric
      "ternary_operator_non_ascii.txt",

      # The receiver's symbol argument is lexed as a label.
      "singleton_receiver_symbol_argument.txt",
    ]

    # These files contain code that is being parsed incorrectly by the parser
    # gem, and therefore we don't want to compare against our translation.
    skip_incorrect = [
      # https://github.com/whitequark/parser/issues/1017
      "spanning_heredoc.txt",
      "spanning_heredoc_newlines.txt",

      # https://github.com/whitequark/parser/issues/1021
      "seattlerb/heredoc_nested.txt",

      # https://github.com/whitequark/parser/issues/1016
      "whitequark/unary_num_pow_precedence.txt",

      # https://github.com/whitequark/parser/issues/950
      "whitequark/dedenting_interpolating_heredoc_fake_line_continuation.txt",

      # Contains an escaped multibyte character. This is supposed to drop to backslash
      "seattlerb/regexp_escape_extended.txt",

      # https://github.com/whitequark/parser/issues/1020
      # These contain consecutive \r characters, followed by \n. Prism only receives
      # the already modified source buffer which dropped one \r but must know the
      # original code to parse it correctly.
      "seattlerb/heredoc_with_extra_carriage_returns_windows.txt",
      "seattlerb/heredoc_with_only_carriage_returns_windows.txt",
      "seattlerb/heredoc_with_only_carriage_returns.txt",

      # https://github.com/whitequark/parser/issues/1026
      # Regex with \c escape
      "unescaping.txt",
      "seattlerb/regexp_esc_C_slash.txt",

      # https://github.com/whitequark/parser/issues/1084
      "unary_method_calls.txt",
    ]

    # These files are failing to translate their lexer output into the lexer
    # output expected by the parser gem, so we'll skip them for now.
    skip_tokens = [
      "embdoc_no_newline_at_end.txt",
      "seattlerb/heredoc_unicode.txt",
      "seattlerb/parse_line_heredoc.txt",
      "seattlerb/pct_w_heredoc_interp_nested.txt",
      "unparser/corpus/literal/assignment.txt",
      "unparser/corpus/literal/literal.txt",
      "whitequark/forward_arg_with_open_args.txt"
    ]

    Fixture.each_for_version(except: skip_syntax_error, version: "3.3") do |fixture|
      define_method(fixture.test_name) do
        assert_equal_parses(
          fixture,
          compare_asts: !skip_incorrect.include?(fixture.path),
          compare_tokens: !skip_tokens.include?(fixture.path),
          compare_comments: fixture.path != "embdoc_no_newline_at_end.txt"
        )
      end
    end

    def test_non_prism_builder_class_deprecated
      warnings = capture_warnings { Prism::Translation::Parser33.new(Parser::Builders::Default.new) }

      assert_include(warnings, "#{__FILE__}:#{__LINE__ - 2}")
      assert_include(warnings, "is not a `Prism::Translation::Parser::Builder` subclass")

      warnings = capture_warnings { Prism::Translation::Parser33.new }
      assert_empty(warnings)
    end

    if RUBY_VERSION >= "3.3"
      def test_current_parser_for_current_ruby
        major, minor = CURRENT_MAJOR_MINOR.split(".")
        # Let's just hope there never is a Ruby 3.10 or similar
        expected = major.to_i * 10 + minor.to_i
        assert_equal(expected, Translation::ParserCurrent.new.version)
      end
    end

    def test_invalid_syntax
      code = <<~RUBY
        foo do
          case bar
          when
          end
        end
      RUBY
      buffer = Parser::Source::Buffer.new("(string)")
      buffer.source = code

      parser = Prism::Translation::Parser33.new
      parser.diagnostics.all_errors_are_fatal = true
      assert_raise(Parser::SyntaxError) { parser.tokenize(buffer) }
    end

    # These regular expressions are valid to prism, which accepts any property
    # name in UTF-8, but do not compile in Ruby, so the builder reports them.
    def test_invalid_regexp_match_receiver
      ["/(?:a)\\p{Foo}/ =~ x", "/(?<a>a)\\p{Foo}/ =~ x"].each do |code|
        buffer = Parser::Source::Buffer.new("(string)")
        buffer.source = code

        diagnostics = []
        parser = Prism::Translation::Parser34.new
        parser.diagnostics.all_errors_are_fatal = false
        parser.diagnostics.consumer = ->(diagnostic) { diagnostics << diagnostic }
        ast, = parser.tokenize(buffer)

        errors = diagnostics.select { |diagnostic| diagnostic.level == :error }
        assert_equal([:invalid_regexp], errors.map(&:reason), code)
        assert_nil(ast, code)
      end
    end

    def test_builder_errors_after_the_first_are_reported
      buffer = Parser::Source::Buffer.new("(string)")
      buffer.source = "/(?:a)\\p{Foo}/ =~ x\n/(?:a)\\p{Bar}/ =~ y\n"

      diagnostics = []
      parser = Prism::Translation::Parser34.new
      parser.diagnostics.all_errors_are_fatal = false
      parser.diagnostics.consumer = ->(diagnostic) { diagnostics << diagnostic }
      ast, = parser.tokenize(buffer)

      errors = diagnostics.select { |diagnostic| diagnostic.level == :error }
      assert_equal([:invalid_regexp, :invalid_regexp], errors.map(&:reason))
      assert_equal([1, 2], errors.map { |error| error.location.line })
      assert_nil(ast)
    end

    def test_parse_returns_nil_on_syntax_error
      buffer = Parser::Source::Buffer.new("(string)")
      buffer.source = "1 + \n"

      parser = Prism::Translation::Parser34.new
      parser.diagnostics.all_errors_are_fatal = false
      parser.diagnostics.consumer = ->(*) {}

      assert_nil(parser.parse(buffer))
      assert_nil(parser.parse_with_comments(buffer)[0])
    end

    # Escapes are read byte by byte, so these put characters that are not
    # ASCII right after a backslash, and around other escapes, in each kind of
    # literal that unescapes like a double-quoted string.
    def test_escapes_around_multibyte_characters
      [
        %q{"\é"},
        %q{"a\éb"},
        %q{"\あ\n"},
        %q{"\😀x"},
        %q{"\\\\\é"},
        %Q{"é\\\nあ"},
        %q{"é\u00e9\u{e9 3042}あ"},
        %q{"\u{1F600}\😀\uFFFF"},
        %q{"\xe3\x81\x82"},
        %q{"\343\201\202"},
        %q{"\xe3\x81"},
        %q{"\c?"},
        %q{"\M-\c?"},
        %q{"\c\x41\c?"},
        %q{%Q(\é\))},
        %q{%(\é\))},
        %q{%W[\é a\ b]},
        %q{%I[\é a\ b]},
        %q{:"\é"},
        %q{?\é},
        %q{`\é`},
        %q{x = "\é#{1}\あ"},
        %Q{<<~E\n  \\é\n    \\tあ\nE\n},
        %Q{<<-"E"\n\\😀\\n\nE\n},
        %Q{# encoding: binary\n"\\xe3\\x81\\x82\\M-\\c?\\377\\\\"}.b
      ].each do |source|
        assert_equal_escapes(source)
      end
    end

    def test_escapes_numeric_and_control_edge_cases
      [
        %q{"\a\b\e\f\n\r\s\t\v\\\\"},
        %q{"\0\7\07\77\101\377\777\7778\08"},
        %q{"\x0\x4\x41\xff\xFF\x41z\x4z"},
        %q{"\u0000\u0041\u007f\u0080\u00e9\u07ff\u0800\u3042\ud7ff\ue000\uffff"},
        %Q{"\\u{41}\\u{ 41  42 }\\u{41\t3042 1F600 10FFFF}"},
        %q{"\cA\c?\C-A\C-?\M-A\M-?\M-\c?\M-\C-?\c\x41\C-\x7a\M-\c\x41"},
        %Q{"\\x41" * 10}
      ].each do |source|
        assert_equal_escapes(source)
      end
    end

    # Multibyte encodings such as Shift_JIS, Windows-31J, Big5, and GBK use
    # 0x5c as a valid trailing byte in multibyte characters (e.g. "表" is
    # 0x95 0x5c in Shift_JIS). Unescaping must not mistake that trailing byte
    # for an escape backslash, or a 0x7d trailing byte for a closing "}" in \u{}.
    def test_escapes_with_trail_byte_backslash_encodings
      lexer_class = Prism::Translation::Parser.const_get(:Lexer)

      [
        [Encoding::Shift_JIS, "\x95\\a\\n", "\x95\\a\n"],
        [Encoding::Shift_JIS, "\\u{41\x81\x7d 42}", "AB"],
        [Encoding::Windows_31J, "\x95\\a\\x41", "\x95\\aA"],
        [Encoding::Big5, "\xa5\\a\\n", "\xa5\\a\n"],
        [Encoding::GBK, "\x81\\a\\n", "\x81\\a\n"]
      ].each do |encoding, raw, expected|
        input = raw.b.force_encoding(encoding)
        buffer = Parser::Source::Buffer.new("(#{encoding.name})", 1)
        buffer.raw_source = "".dup.force_encoding(encoding)
        lexer = lexer_class.new(buffer, [], ->(offset) { offset })

        actual = lexer.send(:unescape_string, input, '"')
        assert_equal(expected.b, actual.b, encoding.name)
        assert_equal(encoding, actual.encoding, encoding.name)
      end

      if Prism::BACKEND != :FFI
        buffer = Parser::Source::Buffer.new("(Shift_JIS)", 1)
        buffer.raw_source = "# encoding: Shift_JIS\n\"\x95\\a\\n\"".b
        _, _, tokens = ignore_warnings { Prism::Translation::Parser33.new.tokenize(buffer) }
        string_token = tokens.find { |type, _| type == :tSTRING }

        assert_not_nil(string_token)
        assert_equal("\x95\\a\n".b, string_token[1][0].b)
      end
    end

    def test_unescape_invalid_encoding_and_boundary_cases
      lexer_class = Prism::Translation::Parser.const_get(:Lexer)
      buffer = Parser::Source::Buffer.new("(unescape)", 1)
      buffer.source = ""
      lexer = lexer_class.new(buffer, [], ->(offset) { offset })

      invalid_utf8 = "\xff\\n".b.force_encoding(Encoding::UTF_8)
      assert_raise(ArgumentError) { lexer.send(:unescape_string, invalid_utf8, '"') }

      assert_raise(RangeError) { lexer.send(:unescape_string, '\uD800', '"') }
      assert_raise(RangeError) { lexer.send(:unescape_string, '\u{D800}', '"') }
      assert_raise(RangeError) { lexer.send(:unescape_string, '\u{110000}', '"') }

      assert_equal("abc", lexer.send(:unescape_string, "abc\\", '"'))
      assert_equal("u{41\n42}", lexer.send(:unescape_string, "\\u{41\n42}", '"'))
      assert_equal("xzz", lexer.send(:unescape_string, '\xzz', '"'))
      assert_equal("u123", lexer.send(:unescape_string, '\u123', '"'))
      assert_equal("", lexer.send(:unescape_string, '\u{}', '"'))
    end

    def test_it_block_parameter_syntax
      assert_new_syntax("3.4/it.txt", Prism::Translation::Parser34) do
        s(:begin,
        s(:itblock,
          s(:send, nil, :x), :it,
          s(:lvar, :it)),
        s(:itblock,
          s(:lambda), :it,
          s(:lvar, :it)),
        s(:itblock,
          s(:send, nil, :x), :it,
          s(:send, nil, :f,
            s(:kwargs, s(:pair, s(:sym, :it), s(:lvar, :it))))))
      end
    end

    def test_nil_block_parameter_syntax
      assert_new_syntax("4.1/noblock.txt", Prism::Translation::Parser41) do
        s(:begin,
        s(:def, :foo,
          s(:args,
            s(:blocknilarg)), nil),
        s(:block,
          s(:lambda),
            s(:args,
              s(:blocknilarg)), nil),
        s(:def, :foo,
          s(:args,
            s(:blocknilarg)),
          s(:send, nil, :bar)))
      end
    end

    private

    def assert_equal_parses(fixture, compare_asts: true, compare_tokens: true, compare_comments: true)
      buffer = Parser::Source::Buffer.new(fixture.path, 1)
      buffer.source = fixture.read

      parser = Parser::Ruby33.new
      parser.diagnostics.consumer = ->(*) {}
      parser.diagnostics.all_errors_are_fatal = true

      expected_ast, expected_comments, expected_tokens =
        ignore_warnings { parser.tokenize(buffer) }

      actual_ast, actual_comments, actual_tokens =
        ignore_warnings { Prism::Translation::Parser33.new.tokenize(buffer) }

      if expected_ast == actual_ast
        if !compare_asts && !Fixture.custom_base_path?
          puts "#{fixture.path} is now passing"
        end

        assert_equal expected_ast, actual_ast, -> { assert_equal_asts_message(expected_ast, actual_ast) }

        begin
          assert_equal_tokens(expected_tokens, actual_tokens)
        rescue Test::Unit::AssertionFailedError
          raise if compare_tokens
        else
          puts "#{fixture.path} is now passing" if !compare_tokens && !Fixture.custom_base_path?
        end

        assert_equal_comments(expected_comments, actual_comments) if compare_comments
      elsif compare_asts
        assert_equal expected_ast, actual_ast, -> { assert_equal_asts_message(expected_ast, actual_ast) }
      end
    end

    def assert_equal_escapes(source)
      buffer = Parser::Source::Buffer.new("(string)", 1)
      buffer.source = source

      parser = Parser::Ruby33.new
      parser.diagnostics.consumer = ->(*) {}
      parser.diagnostics.all_errors_are_fatal = true

      expected_ast, _, expected_tokens = ignore_warnings { parser.tokenize(buffer) }
      actual_ast, _, actual_tokens = ignore_warnings { Prism::Translation::Parser33.new.tokenize(buffer) }

      assert_equal expected_ast, actual_ast, source.inspect
      assert_equal_tokens(expected_tokens, actual_tokens)
    end

    def assert_equal_asts_message(expected_ast, actual_ast)
      queue = [[expected_ast, actual_ast]]

      while (left, right = queue.shift)
        if left.type != right.type
          return "expected: #{left.type}\nactual: #{right.type}"
        end

        if left.location != right.location
          return "expected:\n#{left.inspect}\n#{left.location.inspect}\nactual:\n#{right.inspect}\n#{right.location.inspect}"
        end

        if left.type == :str && left.children[0] != right.children[0]
          return "expected: #{left.inspect}\nactual: #{right.inspect}"
        end

        left.children.zip(right.children).each do |left_child, right_child|
          queue << [left_child, right_child] if left_child.is_a?(Parser::AST::Node)
        end
      end

      "expected: #{expected_ast.inspect}\nactual: #{actual_ast.inspect}"
    end

    def assert_equal_tokens(expected_tokens, actual_tokens)
      if expected_tokens != actual_tokens
        index = 0
        max_index = [expected_tokens, actual_tokens].map(&:size).max

        while index <= max_index
          expected_token = expected_tokens.fetch(index, [])
          actual_token = actual_tokens.fetch(index, [])

          index += 1

          # There are a lot of tokens that have very specific meaning according
          # to the context of the parser. We don't expose that information in
          # prism, so we need to normalize these tokens a bit.
          if expected_token[0] == :kDO_BLOCK && actual_token[0] == :kDO
            actual_token[0] = expected_token[0]
          end

          # Now we can assert that the tokens are actually equal.
          assert_equal expected_token, actual_token, -> {
            "expected: #{expected_token.inspect}\n" \
            "actual: #{actual_token.inspect}"
          }
        end
      end
    end

    def assert_equal_comments(expected_comments, actual_comments)
      assert_equal expected_comments, actual_comments, -> {
        "expected: #{expected_comments.inspect}\n" \
        "actual: #{actual_comments.inspect}"
      }
    end

    def assert_new_syntax(path, parser, &sexp)
      fixture_path = Pathname(__dir__).join("../../../test/prism/fixtures", path)

      buffer = Parser::Source::Buffer.new(fixture_path)
      buffer.source = fixture_path.read
      actual_ast = parser.new.tokenize(buffer)[0]

      assert_equal(parse_sexp(&sexp), actual_ast.to_sexp)
    end

    def parse_sexp(&block)
      Class.new { extend AST::Sexp }.instance_eval(&block).to_sexp
    end
  end
end
