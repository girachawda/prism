# frozen_string_literal: true
# :markup: markdown

module Prism
  module Translation
    class Parser
      # Accepts a list of prism tokens and converts them into the expected
      # format for the parser gem.
      class Lexer # :nodoc:
        # These tokens are always skipped
        TYPES_ALWAYS_SKIP = Set.new(%i[IGNORED_NEWLINE __END__ EOF])
        private_constant :TYPES_ALWAYS_SKIP

        # The direct translating of types between the two lexers.
        TYPES = {
          # These tokens should never appear in the output of the lexer.
          EMBDOC_END: nil,
          EMBDOC_LINE: nil,

          # These tokens have more or less direct mappings.
          AMPERSAND: :tAMPER2,
          AMPERSAND_AMPERSAND: :tANDOP,
          AMPERSAND_AMPERSAND_EQUAL: :tOP_ASGN,
          AMPERSAND_DOT: :tANDDOT,
          AMPERSAND_EQUAL: :tOP_ASGN,
          BACK_REFERENCE: :tBACK_REF,
          BACKTICK: :tBACK_REF2,
          BANG: :tBANG,
          BANG_EQUAL: :tNEQ,
          BANG_TILDE: :tNMATCH,
          BRACE_LEFT: :tLCURLY,
          BRACE_LEFT_ARGUMENT: :tLBRACE_ARG,
          BRACE_LEFT_HASH: :tLBRACE,
          BRACE_RIGHT: :tRCURLY,
          BRACKET_LEFT: :tLBRACK2,
          BRACKET_LEFT_ARRAY: :tLBRACK,
          BRACKET_LEFT_RIGHT: :tAREF,
          BRACKET_LEFT_RIGHT_EQUAL: :tASET,
          BRACKET_RIGHT: :tRBRACK,
          CARET: :tCARET,
          CARET_EQUAL: :tOP_ASGN,
          CHARACTER_LITERAL: :tCHARACTER,
          CLASS_VARIABLE: :tCVAR,
          COLON: :tCOLON,
          COLON_COLON: :tCOLON2,
          COMMA: :tCOMMA,
          COMMENT: :tCOMMENT,
          CONSTANT: :tCONSTANT,
          DOT: :tDOT,
          DOT_DOT: :tDOT2,
          DOT_DOT_DOT: :tDOT3,
          EMBDOC_BEGIN: :tCOMMENT,
          EMBEXPR_BEGIN: :tSTRING_DBEG,
          EMBEXPR_END: :tSTRING_DEND,
          EMBVAR: :tSTRING_DVAR,
          EQUAL: :tEQL,
          EQUAL_EQUAL: :tEQ,
          EQUAL_EQUAL_EQUAL: :tEQQ,
          EQUAL_GREATER: :tASSOC,
          EQUAL_TILDE: :tMATCH,
          FLOAT: :tFLOAT,
          FLOAT_IMAGINARY: :tIMAGINARY,
          FLOAT_RATIONAL: :tRATIONAL,
          FLOAT_RATIONAL_IMAGINARY: :tIMAGINARY,
          GLOBAL_VARIABLE: :tGVAR,
          GREATER: :tGT,
          GREATER_EQUAL: :tGEQ,
          GREATER_GREATER: :tRSHFT,
          GREATER_GREATER_EQUAL: :tOP_ASGN,
          HEREDOC_START: :tSTRING_BEG,
          HEREDOC_END: :tSTRING_END,
          IDENTIFIER: :tIDENTIFIER,
          INSTANCE_VARIABLE: :tIVAR,
          INTEGER: :tINTEGER,
          INTEGER_IMAGINARY: :tIMAGINARY,
          INTEGER_RATIONAL: :tRATIONAL,
          INTEGER_RATIONAL_IMAGINARY: :tIMAGINARY,
          KEYWORD_ALIAS: :kALIAS,
          KEYWORD_AND: :kAND,
          KEYWORD_BEGIN: :kBEGIN,
          KEYWORD_BEGIN_UPCASE: :klBEGIN,
          KEYWORD_BREAK: :kBREAK,
          KEYWORD_CASE: :kCASE,
          KEYWORD_CLASS: :kCLASS,
          KEYWORD_DEF: :kDEF,
          KEYWORD_DEFINED: :kDEFINED,
          KEYWORD_DO: :kDO,
          KEYWORD_DO_BLOCK: :kDO_BLOCK,
          KEYWORD_DO_LAMBDA: :kDO_LAMBDA,
          KEYWORD_DO_LOOP: :kDO_COND,
          KEYWORD_END: :kEND,
          KEYWORD_END_UPCASE: :klEND,
          KEYWORD_ENSURE: :kENSURE,
          KEYWORD_ELSE: :kELSE,
          KEYWORD_ELSIF: :kELSIF,
          KEYWORD_FALSE: :kFALSE,
          KEYWORD_FOR: :kFOR,
          KEYWORD_IF: :kIF,
          KEYWORD_IF_MODIFIER: :kIF_MOD,
          KEYWORD_IN: :kIN,
          KEYWORD_MODULE: :kMODULE,
          KEYWORD_NEXT: :kNEXT,
          KEYWORD_NIL: :kNIL,
          KEYWORD_NOT: :kNOT,
          KEYWORD_OR: :kOR,
          KEYWORD_REDO: :kREDO,
          KEYWORD_RESCUE: :kRESCUE,
          KEYWORD_RESCUE_MODIFIER: :kRESCUE_MOD,
          KEYWORD_RETRY: :kRETRY,
          KEYWORD_RETURN: :kRETURN,
          KEYWORD_SELF: :kSELF,
          KEYWORD_SUPER: :kSUPER,
          KEYWORD_THEN: :kTHEN,
          KEYWORD_TRUE: :kTRUE,
          KEYWORD_UNDEF: :kUNDEF,
          KEYWORD_UNLESS: :kUNLESS,
          KEYWORD_UNLESS_MODIFIER: :kUNLESS_MOD,
          KEYWORD_UNTIL: :kUNTIL,
          KEYWORD_UNTIL_MODIFIER: :kUNTIL_MOD,
          KEYWORD_WHEN: :kWHEN,
          KEYWORD_WHILE: :kWHILE,
          KEYWORD_WHILE_MODIFIER: :kWHILE_MOD,
          KEYWORD_YIELD: :kYIELD,
          KEYWORD___ENCODING__: :k__ENCODING__,
          KEYWORD___FILE__: :k__FILE__,
          KEYWORD___LINE__: :k__LINE__,
          LABEL: :tLABEL,
          LABEL_END: :tLABEL_END,
          LAMBDA_BEGIN: :tLAMBEG,
          LESS: :tLT,
          LESS_EQUAL: :tLEQ,
          LESS_EQUAL_GREATER: :tCMP,
          LESS_LESS: :tLSHFT,
          LESS_LESS_EQUAL: :tOP_ASGN,
          METHOD_NAME: :tFID,
          MINUS: :tMINUS,
          MINUS_EQUAL: :tOP_ASGN,
          MINUS_GREATER: :tLAMBDA,
          NEWLINE: :tNL,
          NEWLINE_TERMINATOR: :tNL,
          NUMBERED_REFERENCE: :tNTH_REF,
          PARENTHESIS_LEFT: :tLPAREN2,
          PARENTHESIS_LEFT_GROUPING: :tLPAREN,
          PARENTHESIS_LEFT_PARENTHESES: :tLPAREN_ARG,
          PARENTHESIS_RIGHT: :tRPAREN,
          PERCENT: :tPERCENT,
          PERCENT_EQUAL: :tOP_ASGN,
          PERCENT_LOWER_I: :tQSYMBOLS_BEG,
          PERCENT_LOWER_W: :tQWORDS_BEG,
          PERCENT_UPPER_I: :tSYMBOLS_BEG,
          PERCENT_UPPER_W: :tWORDS_BEG,
          PERCENT_LOWER_X: :tXSTRING_BEG,
          PLUS: :tPLUS,
          PLUS_EQUAL: :tOP_ASGN,
          PIPE_EQUAL: :tOP_ASGN,
          PIPE: :tPIPE,
          PIPE_PIPE: :tOROP,
          PIPE_PIPE_EQUAL: :tOP_ASGN,
          QUESTION_MARK: :tEH,
          REGEXP_BEGIN: :tREGEXP_BEG,
          REGEXP_END: :tSTRING_END,
          SEMICOLON: :tSEMI,
          SLASH: :tDIVIDE,
          SLASH_EQUAL: :tOP_ASGN,
          STAR: :tSTAR2,
          STAR_EQUAL: :tOP_ASGN,
          STAR_STAR: :tPOW,
          STAR_STAR_EQUAL: :tOP_ASGN,
          STRING_BEGIN: :tSTRING_BEG,
          STRING_CONTENT: :tSTRING_CONTENT,
          STRING_END: :tSTRING_END,
          SYMBOL_BEGIN: :tSYMBEG,
          TILDE: :tTILDE,
          UAMPERSAND: :tAMPER,
          UCOLON_COLON: :tCOLON3,
          UDOT_DOT: :tBDOT2,
          UDOT_DOT_DOT: :tBDOT3,
          UMINUS: :tUMINUS,
          UMINUS_NUM: :tUNARY_NUM,
          UPLUS: :tUPLUS,
          USTAR: :tSTAR,
          USTAR_STAR: :tDSTAR,
          WORDS_SEP: :tSPACE,
          WORDS_SEP_IMPLICIT: :tSPACE,
          XSTRING_BEGIN: :tXSTRING_BEG
        }

        # Heredocs are complex and require us to keep track of a bit of info to refer to later
        HeredocData = Struct.new(:identifier, :common_whitespace, keyword_init: true)

        private_constant :TYPES, :HeredocData

        # The Parser::Source::Buffer that the tokens were lexed from.
        attr_reader :source_buffer

        # An array of tuples that contain prism tokens and their associated lex
        # state when they were lexed.
        attr_reader :lexed

        # A hash that maps offsets in bytes to offsets in characters.
        attr_reader :offset_cache

        # Initialize the lexer with the given source buffer, prism tokens, and
        # offset cache.
        def initialize(source_buffer, lexed, offset_cache)
          @source_buffer = source_buffer
          @lexed = lexed
          @offset_cache = offset_cache
        end

        Range = ::Parser::Source::Range
        private_constant :Range

        # Convert the prism tokens into the expected format for the parser gem.
        def to_a
          tokens = []

          index = 0
          length = lexed.length

          heredoc_stack = []
          quote_stack = []

          # The parser gem emits the newline tokens for comments out of order. This saves
          # that token location to emit at a later time to properly line everything up.
          # https://github.com/whitequark/parser/issues/1025
          comment_newline_location = nil

          while index < length
            token = lexed[index]
            index += 1
            next if TYPES_ALWAYS_SKIP.include?(token.type)

            type = TYPES.fetch(token.type)
            value = token.value
            location = range(token.location.start_offset, token.location.end_offset)

            # A newline deferred past a run of comments is emitted before the
            # token that follows the last comment.
            if comment_newline_location && type != :tCOMMENT
              tokens << [:tNL, [nil, comment_newline_location]]
              comment_newline_location = nil
            end

            case type
            when :tCHARACTER
              value.delete_prefix!("?")
              # Character literals behave similar to double-quoted strings. We can use the same escaping mechanism.
              value = unescape_string(value, "?")
            when :tCOMMENT
              if token.type == :EMBDOC_BEGIN

                while !((next_token = lexed[index]) && next_token.type == :EMBDOC_END) && (index < length - 1)
                  value += next_token.value
                  index += 1
                end

                value += next_token.value
                location = range(token.location.start_offset, next_token.location.end_offset)
                index += 1
              else
                # A carriage return before the terminating newline is part of
                # the comment token but not of the comment's value.
                location = range(token.location.start_offset, token.location.end_offset - 1) if value.chomp!
              end
            when :tNL
              next_token = lexed[index]
              # Newlines after comments are emitted out of order.
              if next_token&.type == :COMMENT
                comment_newline_location = location
                next
              end

              value = nil
            when :tFLOAT
              value = parse_float(value)
            when :tIMAGINARY
              value = parse_complex(value)
            when :tINTEGER
              if value.start_with?("+")
                tokens << [:tUNARY_NUM, ["+", range(token.location.start_offset, token.location.start_offset + 1)]]
                location = range(token.location.start_offset + 1, token.location.end_offset)
              end

              value = parse_integer(value)
            when :tLABEL
              value.chomp!(":")
            when :tLABEL_END
              value.chomp!(":")
            when :tNTH_REF
              value = parse_integer(value.delete_prefix("$"))
            when :tOP_ASGN
              value.chomp!("=")
            when :tRATIONAL
              value = parse_rational(value)
            when :tSPACE
              location = range(token.location.start_offset, token.location.start_offset + percent_array_leading_whitespace(value))
              value = nil
            when :tSTRING_BEG
              next_token = lexed[index]
              next_next_token = lexed[index + 1]
              basic_quotes = value == '"' || value == "'"

              if basic_quotes && next_token&.type == :STRING_END
                next_location = token.location.join(next_token.location)
                type = :tSTRING
                value = ""
                location = range(next_location.start_offset, next_location.end_offset)
                index += 1
              elsif value.start_with?("'", '"', "%")
                if next_token&.type == :STRING_CONTENT && next_next_token&.type == :STRING_END
                  string_value = next_token.value
                  if simplify_string?(string_value, value)
                    next_location = token.location.join(next_next_token.location)
                    if percent_array?(value)
                      value = percent_array_unescape(string_value)
                    else
                      value = unescape_string(string_value, value)
                    end
                    type = :tSTRING
                    location = range(next_location.start_offset, next_location.end_offset)
                    index += 2
                    tokens << [type, [value, location]]

                    next
                  end
                end

                quote_stack.push(value)
              elsif token.type == :HEREDOC_START
                quote = value[2] == "-" || value[2] == "~" ? value[3] : value[2]
                heredoc_type = value[2] == "-" || value[2] == "~" ? value[2] : ""
                heredoc = HeredocData.new(
                  identifier: value.match(/<<[-~]?["'`]?(?<heredoc_identifier>.*?)["'`]?\z/)[:heredoc_identifier],
                  common_whitespace: 0,
                )

                if quote == "`"
                  type = :tXSTRING_BEG
                end

                # The parser gem trims whitespace from squiggly heredocs. We must record
                # the most common whitespace to later remove.
                if heredoc_type == "~" || heredoc_type == "`"
                  heredoc.common_whitespace = calculate_heredoc_whitespace(index)
                end

                if quote == "'" || quote == '"' || quote == "`"
                  value = "<<#{quote}"
                else
                  value = '<<"'
                end

                heredoc_stack.push(heredoc)
                quote_stack.push(value)
              end
            when :tSTRING_CONTENT
              is_percent_array = percent_array?(quote_stack.last)

              if (lines = token.value.lines).one?
                # Prism usually emits a single token for strings with line continuations.
                # For squiggly heredocs they are not joined so we do that manually here.
                current_string = +""
                current_length = 0
                start_offset = token.location.start_offset
                loop do
                  value = token.value
                  current_length += value.bytesize
                  # Heredoc interpolation can have multiple STRING_CONTENT nodes on the same line.
                  prev_token = lexed[index - 2] if index - 2 >= 0
                  is_first_token_on_line = prev_token && token.location.start_line != prev_token.location.start_line
                  # The parser gem only removes indentation when the heredoc is not nested
                  not_nested = heredoc_stack.size == 1
                  if is_percent_array
                    value = percent_array_unescape(token.value)
                  elsif is_first_token_on_line && not_nested && (current_heredoc = heredoc_stack.last).common_whitespace > 0
                    value = trim_heredoc_whitespace(token.value, current_heredoc)
                  end

                  relevant_backslash_count = if quote_stack.last.start_with?("%W", "%I")
                                               0 # the last backslash escapes the newline
                                             else
                                               token.value[/(\\{1,})\n/, 1]&.length || 0
                                             end
                  continued = relevant_backslash_count.odd? && interpolation?(quote_stack.last)
                  value = value.delete_suffix("\\\n") if continued
                  current_string << unescape_string(value, quote_stack.last)

                  if continued && lexed[index]&.type == :STRING_CONTENT
                    token = lexed[index]
                    index += 1
                    next
                  end

                  unless continued && current_string.empty?
                    tokens << [:tSTRING_CONTENT, [current_string, range(start_offset, start_offset + current_length)]]
                  end
                  break
                end
              else
                # When the parser gem encounters a line continuation inside of a multiline string,
                # it emits a single string node. The backslash (and remaining newline) is removed.
                current_line = +""
                adjustment = 0
                start_offset = token.location.start_offset
                emit = false

                lines.each.with_index do |line, index|
                  chomped_line = line.chomp
                  backslash_count = chomped_line[/\\{1,}\z/]&.length || 0
                  is_interpolation = interpolation?(quote_stack.last)

                  if backslash_count.odd? && (is_interpolation || is_percent_array)
                    if is_percent_array
                      current_line << percent_array_unescape(line)
                      adjustment += 1
                    else
                      chomped_line.delete_suffix!("\\")
                      current_line << chomped_line
                      adjustment += 2
                    end
                    # If the string ends with a line continuation emit the remainder
                    emit = index == lines.count - 1
                  else
                    current_line << line
                    emit = true
                  end

                  if emit && !current_line.empty?
                    end_offset = start_offset + current_line.bytesize + adjustment
                    tokens << [:tSTRING_CONTENT, [unescape_string(current_line, quote_stack.last), range(start_offset, end_offset)]]
                    start_offset = end_offset
                    current_line = +""
                    adjustment = 0
                  end
                end
              end
              next
            when :tSTRING_DVAR
              value = nil
            when :tSTRING_END
              if token.type == :HEREDOC_END && value.end_with?("\n")
                newline_length = value.end_with?("\r\n") ? 2 : 1
                value = heredoc_stack.pop.identifier
                location = range(token.location.start_offset, token.location.end_offset - newline_length)
              elsif token.type == :REGEXP_END
                value = value[0]
                location = range(token.location.start_offset, token.location.start_offset + 1)
              end

              quote_stack.pop
            when :tSYMBEG
              if (next_token = lexed[index]) && next_token.type != :STRING_CONTENT && next_token.type != :EMBEXPR_BEGIN && next_token.type != :EMBVAR && next_token.type != :STRING_END
                next_location = token.location.join(next_token.location)
                type = :tSYMBOL
                value = next_token.value
                value = { "~@" => "~", "!@" => "!" }.fetch(value, value)
                location = range(next_location.start_offset, next_location.end_offset)
                index += 1
              else
                quote_stack.push(value)
              end
            when :tFID
              if !tokens.empty? && tokens.dig(-1, 0) == :kDEF
                type = :tIDENTIFIER
              end
            when :tXSTRING_BEG
              quote_stack.push(value)
            when :tSYMBOLS_BEG, :tQSYMBOLS_BEG, :tWORDS_BEG, :tQWORDS_BEG
              # The separator that delimits the opener from the first word is
              # part of the opener for parser, so it is not emitted separately.
              if (next_token = lexed[index]) && %i[WORDS_SEP WORDS_SEP_IMPLICIT].include?(next_token.type)
                index += 1
              end

              quote_stack.push(value)
            when :tREGEXP_BEG
              quote_stack.push(value)
            end

            tokens << [type, [value, location]]

            if token.type == :REGEXP_END
              tokens << [:tREGEXP_OPT, [token.value[1..], range(token.location.start_offset + 1, token.location.end_offset)]]
            end
          end

          if comment_newline_location
            tokens << [:tNL, [nil, comment_newline_location]]
          end

          tokens
        end

        private

        # Creates a new parser range, taking prisms byte offsets into account
        def range(start_offset, end_offset)
          Range.new(source_buffer, offset_cache[start_offset], offset_cache[end_offset])
        end

        # Parse an integer from the string representation.
        def parse_integer(value)
          Integer(value)
        rescue ArgumentError
          0
        end

        # Parse a float from the string representation.
        def parse_float(value)
          Float(value)
        rescue ArgumentError
          0.0
        end

        # Parse a complex from the string representation.
        def parse_complex(value)
          value.chomp!("i")

          if value.end_with?("r")
            Complex(0, parse_rational(value))
          elsif value.start_with?(/0[BbOoDdXx]/)
            Complex(0, parse_integer(value))
          else
            Complex(0, value)
          end
        rescue ArgumentError
          0i
        end

        # Parse a rational from the string representation.
        def parse_rational(value)
          value.chomp!("r")

          if value.start_with?(/0[BbOoDdXx]/)
            Rational(parse_integer(value))
          else
            Rational(value)
          end
        rescue ArgumentError
          0r
        end

        # Wonky heredoc tab/spaces rules.
        # https://github.com/ruby/prism/blob/v1.3.0/src/prism.c#L10548-L10558
        def calculate_heredoc_whitespace(heredoc_token_index)
          next_token_index = heredoc_token_index
          nesting_level = 0
          previous_line = -1
          result = Float::MAX

          while (next_token = lexed[next_token_index])
            next_token_index += 1
            next_next_token = lexed[next_token_index]
            first_token_on_line = next_token.location.start_column == 0

            # String content inside nested heredocs and interpolation is ignored
            if next_token.type == :HEREDOC_START || next_token.type == :EMBEXPR_BEGIN
              # When interpolation is the first token of a line there is no string
              # content to check against. There will be no common whitespace.
              if nesting_level == 0 && first_token_on_line
                result = 0
              end
              nesting_level += 1
            elsif next_token.type == :HEREDOC_END || next_token.type == :EMBEXPR_END
              nesting_level -= 1
              # When we encountered the matching heredoc end, we can exit
              break if nesting_level == -1
            elsif next_token.type == :STRING_CONTENT && nesting_level == 0 && first_token_on_line
              common_whitespace = 0
              next_token.value[/^\s*/].each_char do |char|
                if char == "\t"
                  common_whitespace = (common_whitespace / 8 + 1) * 8;
                else
                  common_whitespace += 1
                end
              end

              is_first_token_on_line = next_token.location.start_line != previous_line
              # Whitespace is significant if followed by interpolation
              whitespace_only = common_whitespace == next_token.value.length && next_next_token&.location&.start_line != next_token.location.start_line
              if is_first_token_on_line && !whitespace_only && common_whitespace < result
                result = common_whitespace
                previous_line = next_token.location.start_line
              end
            end
          end
          result
        end

        # Wonky heredoc tab/spaces rules.
        # https://github.com/ruby/prism/blob/v1.3.0/src/prism.c#L16528-L16545
        def trim_heredoc_whitespace(string, heredoc)
          trimmed_whitespace = 0
          trimmed_characters = 0
          while (string[trimmed_characters] == "\t" || string[trimmed_characters] == " ") && trimmed_whitespace < heredoc.common_whitespace
            if string[trimmed_characters] == "\t"
              trimmed_whitespace = (trimmed_whitespace / 8 + 1) * 8;
              break if trimmed_whitespace > heredoc.common_whitespace
            else
              trimmed_whitespace += 1
            end
            trimmed_characters += 1
          end

          string[trimmed_characters..]
        end

        # Lookup table mapping ASCII byte values to hexadecimal digit values (0..15).
        HEX_VALUES = Array.new(256).tap do |table|
          (0..9).each { |value| table[0x30 + value] = value }
          (0..5).each do |value|
            table[0x41 + value] = 10 + value
            table[0x61 + value] = 10 + value
          end
        end.freeze
        private_constant :HEX_VALUES

        # Whether String#byteindex is the native Ruby 3.2+ method that accepts a
        # byte offset rather than Prism's Ruby < 3.2 polyfill.
        NATIVE_BYTEINDEX = ("".respond_to?(:byteindex) && "\u00e9a".byteindex("a", 2) == 2)
        private_constant :NATIVE_BYTEINDEX

        # When one of these delimiters is encountered, then the other
        # one is allowed to be escaped as well.
        DELIMITER_SYMETRY = { "[" => "]", "(" => ")", "{" => "}", "<" => ">" }.freeze
        private_constant :DELIMITER_SYMETRY


        # https://github.com/whitequark/parser/blob/v3.3.6.0/lib/parser/lexer-strings.rl#L14
        REGEXP_META_CHARACTERS = ["\\", "$", "(", ")", "*", "+", ".", "<", ">", "?", "[", "]", "^", "{", "|", "}"]
        private_constant :REGEXP_META_CHARACTERS

        # Apply Ruby string escaping rules
        def unescape_string(string, quote)
          # In single-quoted heredocs, everything is taken literally.
          return string if quote == "<<'"

          # OPTIMIZATION: Assume that few strings need escaping to speed up the common case.
          return string unless string.include?("\\")

          # Enclosing character for the string. `"` for `"foo"`, `{` for `%w{foo}`, etc.
          delimiter = quote[-1]

          if regexp?(quote)
            # Should be escaped handled to single-quoted heredocs. The only character that is
            # allowed to be escaped is the delimiter, except when that also has special meaning
            # in the regexp. Since all the symetry delimiters have special meaning, they don't need
            # to be considered separately.
            if REGEXP_META_CHARACTERS.include?(delimiter)
              string
            else
              # There can never be an even amount of backslashes. It would be a syntax error.
              string.gsub(/\\(#{Regexp.escape(delimiter)})/, '\1')
            end
          elsif interpolation?(quote)
            encoding = string.encoding

            # Matching a regular expression against a string with an invalid byte
            # sequence raises, so unescaping one raises the same error.
            raise ArgumentError, "invalid byte sequence in #{encoding}" unless string.valid_encoding?

            # Escape sequences are made of ASCII characters, so they are read from a
            # binary view of the string, where every offset is a byte offset.
            bytes = encoding == Encoding::BINARY ? string : string.b
            offset = 0

            # Appending individual escape sequences may force the string out of its intended
            # encoding. Start out with binary and force it back later.
            result = "".b

            # In UTF-8, BINARY, US-ASCII, and ASCII-only strings, 0x5c ("\") can
            # never appear as a multibyte trailing byte, so a direct binary index
            # is exact. For stateful/multibyte encodings such as Shift_JIS, Big5,
            # or GBK where 0x5c can be a trailing byte, find backslashes respecting
            # character boundaries.
            if encoding == Encoding::UTF_8 || encoding == Encoding::BINARY || encoding == Encoding::US_ASCII || string.ascii_only?
              while (index = bytes.index("\\", offset))
                result << bytes.byteslice(offset, index - offset) if index > offset
                offset = escape_read(result, string, bytes, index + 1)
              end
            else
              while (index = next_backslash(string, offset))
                result << bytes.byteslice(offset, index - offset) if index > offset
                offset = escape_read(result, string, bytes, index + 1)
              end
            end

            # Add remaining chars
            result << bytes.byteslice(offset..) if offset < bytes.bytesize
            result.force_encoding(source_buffer.source.encoding)
          else
            delimiters = Regexp.escape("#{delimiter}#{DELIMITER_SYMETRY[delimiter]}")
            string.gsub(/\\([\\#{delimiters}])/, '\1')
          end
        end

        # Certain strings are merged into a single string token.
        def simplify_string?(value, quote)
          case quote
          when "'"
            # Only simplify 'foo'
            !value.include?("\n")
          when '"'
            # Simplify when every line ends with a line continuation, or it is the last line
            value.lines.all? do |line|
              !line.end_with?("\n") || line[/(\\*)$/, 1]&.length&.odd?
            end
          else
            # %q and similar are never simplified
            false
          end
        end

        # Escape a byte value, given the control and meta flags.
        def escape_build(value, control, meta)
          value &= 0x9f if control
          value |= 0x80 if meta
          value & 0xff
        end

        # Find the byte offset of the next backslash at or after the given byte
        # offset, respecting character boundaries in the string's encoding.
        def next_backslash(string, offset)
          if NATIVE_BYTEINDEX
            begin
              return string.byteindex("\\", offset)
            rescue IndexError
              # A previous single-byte fallback escape left offset mid-character.
              tail = string.byteslice(offset..)
              if tail && (tail_index = tail.byteindex("\\"))
                return offset + tail_index
              end
              return nil
            end
          end

          tail = string.byteslice(offset..)
          if tail && (char_index = tail.index("\\"))
            offset + tail.slice(0, char_index).bytesize
          end
        end

        # Read the escape that starts at the given byte offset, just after a
        # backslash. Push the unescaped value into the result, and return the
        # byte offset after the escape. The escape is read from the binary view
        # of the string, while the string itself decides which characters are
        # printable in its encoding.
        def escape_read(result, string, bytes, offset)
          control = false
          meta = false

          while (byte = bytes.getbyte(offset))
            case byte
            when 0x0a # "\n"
              # Line continuation
              return offset + 1
            when 0x61 # "a"
              result << 0x07
              return offset + 1
            when 0x62 # "b"
              result << 0x08
              return offset + 1
            when 0x65 # "e"
              result << 0x1b
              return offset + 1
            when 0x66 # "f"
              result << 0x0c
              return offset + 1
            when 0x6e # "n"
              result << 0x0a
              return offset + 1
            when 0x72 # "r"
              result << 0x0d
              return offset + 1
            when 0x73 # "s"
              result << 0x20
              return offset + 1
            when 0x74 # "t"
              result << 0x09
              return offset + 1
            when 0x76 # "v"
              result << 0x0b
              return offset + 1
            when 0x5c # "\\"
              result << 0x5c
              return offset + 1
            when 0x30, 0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37 # "0".."7"
              # \nnn
              value = byte - 0x30
              offset += 1
              if (next_byte = bytes.getbyte(offset)) && next_byte >= 0x30 && next_byte <= 0x37
                value = (value << 3) | (next_byte - 0x30)
                offset += 1
                if (next_byte = bytes.getbyte(offset)) && next_byte >= 0x30 && next_byte <= 0x37
                  value = (value << 3) | (next_byte - 0x30)
                  offset += 1
                end
              end
              value = escape_build(value, control, meta) if control || meta
              result << (value & 0xff)
              return offset
            when 0x78 # "x"
              # \xnn
              if (b1 = bytes.getbyte(offset + 1)) && (h1 = HEX_VALUES[b1])
                if (b2 = bytes.getbyte(offset + 2)) && (h2 = HEX_VALUES[b2])
                  value = (h1 << 4) | h2
                  value = escape_build(value, control, meta) if control || meta
                  result << value
                  return offset + 3
                else
                  value = control || meta ? escape_build(h1, control, meta) : h1
                  result << value
                  return offset + 2
                end
              end
            when 0x75 # "u"
              # \unnnn
              if (b1 = bytes.getbyte(offset + 1)) && (h1 = HEX_VALUES[b1])
                if (b2 = bytes.getbyte(offset + 2)) && (h2 = HEX_VALUES[b2]) &&
                   (b3 = bytes.getbyte(offset + 3)) && (h3 = HEX_VALUES[b3]) &&
                   (b4 = bytes.getbyte(offset + 4)) && (h4 = HEX_VALUES[b4])
                  append_utf8(result, (h1 << 12) | (h2 << 8) | (h3 << 4) | h4)
                  return offset + 5
                end
              elsif b1 == 0x7b # "{"
                if (next_offset = read_unicode_list(result, string, bytes, offset + 2))
                  return next_offset
                end
              end
            when 0x63 # "c"
              # \cx where x is a printable character
              if (target = escape_target(string, bytes, offset + 1))
                control = true
                offset = target
                next
              end
            when 0x43 # "C"
              # \C-x where x is a printable character
              if bytes.getbyte(offset + 1) == 0x2d && (target = escape_target(string, bytes, offset + 2)) # ASCII '-'
                control = true
                offset = target
                next
              end
            when 0x4d # "M"
              # \M-x where x is a printable character
              if bytes.getbyte(offset + 1) == 0x2d && (target = escape_target(string, bytes, offset + 2)) # ASCII '-'
                meta = true
                offset = target
                next
              end
            end

            # Something else after an escape.
            if control && byte == 0x3f # ASCII '?'
              result << escape_build(0x7f, false, meta)
            elsif control || meta
              result << escape_build(byte, control, meta)
            else
              result << byte
            end
            return offset + 1
          end

          # The string ends with a backslash.
          offset
        end

        # Read a \u{...} escape starting at the byte offset just after "{".
        # Returns the byte offset after the closing "}", or nil if there is no
        # matching closing brace on the same line.
        def read_unicode_list(result, string, bytes, pos)
          # https://github.com/whitequark/parser/issues/856
          return pos + 1 if bytes.getbyte(pos) == 0x7d # "}"

          saved_len = result.bytesize
          size = bytes.bytesize
          cur = pos
          fallback = false

          while cur < size
            byte = bytes.getbyte(cur)
            if byte == 0x7d # "}"
              return cur + 1
            elsif byte == 0x20 || byte == 0x09 # " " or "\t"
              cur += 1
            elsif (hex = HEX_VALUES[byte])
              codepoint = hex
              cur += 1
              while cur < size && (hex = HEX_VALUES[bytes.getbyte(cur)])
                codepoint = (codepoint << 4) | hex
                cur += 1
                if codepoint > 0x10ffff
                  fallback = true
                  break
                end
              end
              break if fallback

              next_byte = bytes.getbyte(cur)
              break if next_byte.nil?

              if (next_byte != 0x7d && next_byte != 0x20 && next_byte != 0x09) ||
                 (codepoint >= 0xd800 && codepoint <= 0xdfff)
                fallback = true
                break
              end

              append_utf8(result, codepoint)
            elsif byte == 0x0a # "\n"
              break
            else
              fallback = true
              break
            end
          end

          result.slice!(saved_len, result.bytesize - saved_len) if result.bytesize > saved_len
          return nil unless fallback

          close = bytes.index("}", cur)
          return nil unless close

          newline = bytes.index("\n", cur)
          return nil if newline && newline < close

          encoding = string.encoding
          if encoding == Encoding::UTF_8 || encoding == Encoding::BINARY || encoding == Encoding::US_ASCII
            bytes.byteslice(pos, close - pos).split.each do |unicode|
              result << unicode.hex.chr(Encoding::UTF_8).b
            end
            close + 1
          else
            line = string.byteslice((pos - 2)...(newline || size))
            if line && (match = /\Au\{(.*?)\}/.match(line))
              match[1].split.each do |unicode|
                result << unicode.hex.chr(Encoding::UTF_8).b
              end
              (pos - 2) + match[0].bytesize
            end
          end
        end

        # Encode a Unicode scalar value directly as UTF-8 bytes into result.
        # Surrogates and out-of-range codepoints delegate to Integer#chr so Ruby
        # raises the same RangeError.
        def append_utf8(result, codepoint)
          if codepoint < 0x80
            result << codepoint
          elsif codepoint < 0x800
            result << (0xc0 | (codepoint >> 6)) << (0x80 | (codepoint & 0x3f))
          elsif codepoint < 0xd800 || (codepoint >= 0xe000 && codepoint < 0x10000)
            result << (0xe0 | (codepoint >> 12)) << (0x80 | ((codepoint >> 6) & 0x3f)) << (0x80 | (codepoint & 0x3f))
          elsif codepoint >= 0x10000 && codepoint <= 0x10ffff
            result << (0xf0 | (codepoint >> 18)) << (0x80 | ((codepoint >> 12) & 0x3f)) << (0x80 | ((codepoint >> 6) & 0x3f)) << (0x80 | (codepoint & 0x3f))
          else
            result << codepoint.chr(Encoding::UTF_8).b
          end
        end

        # The character that \c, \C-, or \M- applies to may follow a backslash,
        # and must be printable. Return the byte offset of that character, or
        # nil if there isn't one.
        def escape_target(string, bytes, offset)
          if bytes.getbyte(offset) == 0x5c && printable?(string, bytes, offset + 1) # ASCII '\'
            offset + 1
          elsif printable?(string, bytes, offset)
            offset
          end
        end

        # Whether the character at the given byte offset of the string is
        # printable in the encoding of the string.
        def printable?(string, bytes, offset)
          byte = bytes.getbyte(offset) or return false

          if byte < 0x80
            # ASCII characters from space to tilde are printable.
            byte >= 0x20 && byte < 0x7f
          elsif string.encoding == Encoding::BINARY
            false
          else
            # No character is longer than 8 bytes, so only those are sliced off
            # rather than the rest of the string.
            string.byteslice(offset, 8).chr.match?(/[[:print:]]/)
          end
        end

        # In a percent array, certain whitespace can be preceeded with a backslash,
        # causing the following characters to be part of the previous element.
        def percent_array_unescape(string)
          string.gsub(/(\\)+[ \f\n\r\t\v]/) do |full_match|
            full_match.delete_prefix!("\\") if Regexp.last_match[1].length.odd?
            full_match
          end
        end

        # For %-arrays whitespace, the parser gem only considers whitespace before the newline.
        def percent_array_leading_whitespace(string)
          return 1 if string.start_with?("\n")

          leading_whitespace = 0
          string.each_char do |c|
            break if c == "\n"
            leading_whitespace += 1
          end
          leading_whitespace
        end

        # Determine if characters preceeded by a backslash should be escaped or not
        def interpolation?(quote)
          !quote.end_with?("'") && !quote.start_with?("%q", "%w", "%i", "%s")
        end

        # Regexp allow interpolation but are handled differently during unescaping
        def regexp?(quote)
          quote == "/" || quote.start_with?("%r")
        end

        # Determine if the string is part of a %-style array.
        def percent_array?(quote)
          quote.start_with?("%w", "%W", "%i", "%I")
        end
      end
    end
  end
end
