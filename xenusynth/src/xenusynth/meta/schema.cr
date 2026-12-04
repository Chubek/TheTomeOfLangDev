module XenuSynth
  module Meta
    class Field
      getter type_name : String
      getter name : String
      getter quantifier : Quantifier

      def initialize(@type_name : String, @name : String, @quantifier : Quantifier)
      end

      def optional? : Bool
        @quantifier == Quantifier::Optional
      end

      def list? : Bool
        @quantifier == Quantifier::ZeroOrMore || @quantifier == Quantifier::OneOrMore
      end
    end

    class Constructor
      getter name : String
      getter type_name : String
      getter fields : Array(Field)

      def initialize(@name : String, @type_name : String, @fields : Array(Field))
      end
    end

    class TypeDecl
      getter name : String
      getter constructors : Array(Constructor)
      getter located : Bool

      def initialize(@name : String, @constructors : Array(Constructor), @located : Bool)
      end
    end

    class Schema
      getter types : Hash(String, TypeDecl)
      getter constructors : Hash(String, Constructor)

      def initialize(@types, @constructors)
      end

      def constructor(name : String) : Constructor?
        @constructors[name]?
      end

      def located?(constructor_name : String) : Bool
        if constructor = @constructors[constructor_name]?
          @types[constructor.type_name].located
        else
          false
        end
      end
    end

    class SchemaReader
      @types = {} of String => TypeDecl
      @constructors = {} of String => Constructor

      def initialize(@block : Block)
      end

      def self.parse(block : Block) : Schema
        new(block).parse
      end

      def parse : Schema
        sections = Text.sections(@block.body, @block.body_line)
        raise error("absyn block is empty") if sections.empty?
        sections.each { |section| parse_section(section) }
        Schema.new(@types, @constructors)
      end

      private def parse_section(section : Text::Section) : Nil
        text = section.text.strip
        return if text.empty?
        eq = Text.find_top_level(text, "=")
        raise error("absyn declaration has no = near line #{section.line}") unless eq
        type_name = text[0, eq].strip
        unless type_name.match(/\A[A-Za-z_][A-Za-z0-9_]*\z/)
          raise error("bad absyn type name #{type_name.inspect}")
        end
        raise error("duplicate absyn type #{type_name}") if @types.has_key?(type_name)

        right = text[eq + 1..].strip
        located = false
        if attr = Text.find_top_level(right, "attributes")
          located = true
          right = right[0, attr].strip
        end

        constructors = Text.split_top_level(right, '|').map do |part|
          parse_constructor(type_name, part.strip, section)
        end
        @types[type_name] = TypeDecl.new(type_name, constructors, located)
        constructors.each do |constructor|
          if @constructors.has_key?(constructor.name)
            raise error("duplicate constructor #{constructor.name}")
          end
          @constructors[constructor.name] = constructor
        end
      end

      private def parse_constructor(type_name : String, text : String,
                                    section : Text::Section) : Constructor
        if text.starts_with?("(")
          fields = parse_fields(inner_parentheses(text, section), section)
          Constructor.new(type_name.capitalize, type_name, fields)
        else
          match = text.match(/\A([A-Za-z_][A-Za-z0-9_]*)\s*(?:\((.*)\))?\z/m)
          raise error("bad constructor near line #{section.line}: #{text.inspect}") unless match
          name = match[1]
          fields = match[2]? ? parse_fields(match[2], section) : [] of Field
          Constructor.new(name, type_name, fields)
        end
      end

      private def inner_parentheses(text : String, section : Text::Section) : String
        open = text.index('(')
        unless open && text.ends_with?(')')
          raise error("malformed field list near line #{section.line}")
        end
        text[(open + 1)..-2]
      end

      private def parse_fields(text : String, section : Text::Section) : Array(Field)
        return [] of Field if text.strip.empty?
        Text.split_top_level(text, ',').map do |part|
          field_text = part.strip
          match = field_text.match(/\A([A-Za-z_][A-Za-z0-9_]*)([?*+]?)\s+([A-Za-z_][A-Za-z0-9_]*)\z/)
          unless match
            raise error("bad field #{field_text.inspect} near line #{section.line}")
          end
          quantifier = case match[2]
          when "?" then Quantifier::Optional
          when "*" then Quantifier::ZeroOrMore
          when "+" then Quantifier::OneOrMore
          else          Quantifier::One
          end
          Field.new(match[1], match[3], quantifier)
        end
      end

      private def error(message : String) : XenuError
        XenuError.new("E_ABSYN_BLOCK", message, @block.span)
      end
    end

    # Validates constructor calls and arities in semantic actions against
    # the absyn schema. This catches drift between syntax and schema before
    # any source program is read.
    module ActionValidator
      extend self

      HELPERS = Set{"text", "span", "some", "pair", "fold_left", "compare_one"}

      def validate(grammar : Grammar, schema : Schema, span : Span? = nil) : Nil
        grammar.productions.each_value do |production|
          production.alternatives.each do |alternative|
            action = alternative.action
            validate_action(action, schema, span) if action
          end
        end
      end

      private def validate_action(action : Action, schema : Schema, span : Span?) : Nil
        case action
        when VarAction, BareAction, StringAction, IntAction
          # Nothing to resolve.
        when ListAction
          action.items.each { |item| validate_action(item, schema, span) }
        when AtAction
          validate_action(action.value, schema, span)
          case location_annotation = action.annotation
          when SpanOfAnnotation
            validate_action(location_annotation.value, schema, span)
          end
        when FieldAction
          validate_action(action.receiver, schema, span)
        when CallAction
          action.args.each { |arg| validate_action(arg, schema, span) }
          return if HELPERS.includes?(action.name)
          constructor = schema.constructor(action.name)
          unless constructor
            raise XenuError.new("E_ACTION_CONSTRUCTOR",
              "action calls unknown constructor #{action.name}", span)
          end
          if constructor.fields.size != action.args.size
            raise XenuError.new("E_ACTION_ARITY",
              "constructor #{action.name} expects #{constructor.fields.size} fields, " \
              "action supplies #{action.args.size}", span)
          end
        end
      end
    end
  end
end
