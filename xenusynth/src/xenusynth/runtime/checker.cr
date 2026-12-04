module XenuSynth
  module Runtime
    enum XType
      Int
      Bool
      Unit

      def display : String
        to_s
      end
    end

    struct SlotInfo
      getter type : XType
      getter mutable : Bool
      getter name : String

      def initialize(@type : XType, @mutable : Bool, @name : String)
      end
    end

    struct BindingInfo
      getter slot : Int32
      getter type : XType
      getter mutable : Bool
      getter name : String

      def initialize(@slot : Int32, @type : XType, @mutable : Bool, @name : String)
      end
    end

    class Checked
      getter program : AstNode
      getter resolution : Hash(Int32, BindingInfo)
      getter types : Hash(Int32, XType)
      getter features : Hash(String, Bool)
      getter slots : Array(SlotInfo)

      def initialize(@program, @resolution, @types, @features, @slots)
      end

      def slot_count : Int32
        @slots.size
      end
    end

    # The shared static pass. Both the evaluator and the bytecode compiler
    # consume Checked, which is why slot resolution cannot live in either
    # backend.
    class Checker
      def initialize(@source : String, @path : String)
        @scopes = [{} of String => BindingInfo]
        @slots = [] of SlotInfo
        @resolution = {} of Int32 => BindingInfo
        @types = {} of Int32 => XType
        @features = {} of String => Bool
      end

      def check(program : AstNode) : Checked
        unless program.kind == "Program"
          raise error("E_UNSUPPORTED", "checked root must be Program", program)
        end
        program.nodes("items").each do |item|
          case item.kind
          when "DefinitionItem"
            check_definition(item.node("defn"))
          when "StatementItem"
            check_statement(item.node("stmt"))
          when "DirectiveItem"
            check_directive(item.node("dir"))
          else
            raise error("E_UNSUPPORTED", "unsupported program item #{item.kind}", item)
          end
        end
        Checked.new(program, @resolution, @types, @features, @slots)
      end

      private def check_directive(node : AstNode) : Nil
        case node.kind
        when "FeatureDirective"
          name = node.identifier("name")
          @features[name] = node.bool("enabled")
        else
          raise error("E_UNSUPPORTED", "unsupported directive #{node.kind}", node)
        end
      end

      private def check_definition(node : AstNode) : Nil
        case node.kind
        when "VariableDefinition"
          bindings = node.nodes("bindings")
          initializers = node.nodes("initializers")
          unless bindings.size == 1 && initializers.size == 1
            raise error("E_UNSUPPORTED",
              "the active profile defines one variable per declaration", node)
          end
          binding = bindings.first
          initializer = initializers.first
          name = binding.identifier("name")
          mutable = binding.bool("mutable")
          initializer_type = infer(initializer)
          if type_annotation = binding.optional("ty")
            declared = datatype_type(type_annotation.as(AstNode))
            if declared != initializer_type
              raise error("E_TYPE",
                "declared #{declared.display} but initializer has #{initializer_type.display}",
                initializer)
            end
          end
          if @scopes.last.has_key?(name)
            raise error_span("E_DUPLICATE",
              "duplicate binding #{name} in this scope", binding.identifier_span("name"))
          end
          slot = @slots.size
          @slots << SlotInfo.new(initializer_type, mutable, name)
          info = BindingInfo.new(slot, initializer_type, mutable, name)
          @resolution[binding.id] = info
          @types[binding.id] = initializer_type
          @scopes.last[name] = info
        else
          raise error("E_UNSUPPORTED", "unsupported definition #{node.kind}", node)
        end
      end

      private def check_statement(node : AstNode) : Nil
        case node.kind
        when "EmptyStatement"
          nil
        when "ExpressionStatement"
          infer(node.node("expr"))
        when "BlockStatement"
          @scopes << ({} of String => BindingInfo)
          begin
            node.nodes("stmts").each { |statement| check_statement(statement) }
          ensure
            @scopes.pop
          end
        when "AssignmentStatement"
          lhs = node.nodes("lhs")
          rhs = node.nodes("rhs")
          unless lhs.size == 1 && rhs.size == 1
            raise error("E_UNSUPPORTED",
              "the active profile assigns one target from one expression", node)
          end
          target = lhs.first
          unless target.kind == "NamedVariable"
            raise error("E_UNSUPPORTED",
              "only named variables are assignable in the active profile", target)
          end
          name = target.identifier("name")
          info = lookup(name)
          unless info
            raise error_span("E_UNBOUND", "unbound variable #{name}", target.identifier_span("name"))
          end
          unless info.mutable
            raise error_span("E_IMMUTABLE", "cannot assign to immutable #{name}",
              target.identifier_span("name"))
          end
          value_type = infer(rhs.first)
          unless value_type == info.type
            raise error("E_TYPE",
              "cannot assign #{value_type.display} to #{info.type.display} #{name}", rhs.first)
          end
          @resolution[target.id] = info
          @types[target.id] = info.type
        when "DefinitionStatement"
          check_definition(node.node("def"))
        when "ConditionalStatement"
          require_type(node.node("cond"), XType::Bool)
          check_statement(node.node("true_arm"))
          if false_arm = node.optional("false_arm")
            check_statement(false_arm.as(AstNode))
          end
        when "LoopStatement"
          start_cond = node.optional("start_cond")
          term_cond = node.list("term_cond")
          loopback = node.optional("loopback_stmt")
          unless start_cond && term_cond.empty? && loopback.nil?
            raise error("E_UNSUPPORTED",
              "the active profile only runs while loops with a start condition", node)
          end
          require_type(start_cond.as(AstNode), XType::Bool)
          check_statement(node.node("blk"))
        else
          raise error("E_UNSUPPORTED", "unsupported statement #{node.kind}", node)
        end
      end

      private def infer(node : AstNode) : XType
        type = case node.kind
        when "LiteralExpression"
          literal = node.node("value")
          case literal.kind
          when "IntegerLiteral" then XType::Int
          when "BooleanLiteral" then XType::Bool
          else
            raise error("E_UNSUPPORTED", "unsupported literal #{literal.kind}", literal)
          end
        when "VariableExpression"
          variable = node.node("var")
          unless variable.kind == "NamedVariable"
            raise error("E_UNSUPPORTED", "unsupported variable #{variable.kind}", variable)
          end
          name = variable.identifier("name")
          info = lookup(name)
          unless info
            raise error_span("E_UNBOUND", "unbound variable #{name}", variable.identifier_span("name"))
          end
          @resolution[variable.id] = info
          info.type
        when "UnaryExpression"
          op = node.symbol("op")
          operand_type = infer(node.node("operand"))
          case op
          when "Positive", "Negative"
            require_equals(operand_type, XType::Int, node.node("operand"))
            XType::Int
          when "LogicalNot"
            require_equals(operand_type, XType::Bool, node.node("operand"))
            XType::Bool
          else
            raise error("E_UNSUPPORTED", "unsupported unary operator #{op}", node)
          end
        when "BinaryExpression"
          op = node.symbol("op")
          unless {"Add", "Subtract", "Multiply", "IntegerDivide", "Modulo"}.includes?(op)
            raise error("E_UNSUPPORTED", "unsupported binary operator #{op}", node)
          end
          require_type(node.node("lhs"), XType::Int)
          require_type(node.node("rhs"), XType::Int)
          XType::Int
        when "LogicalExpression"
          op = node.symbol("op")
          unless {"And", "Or"}.includes?(op)
            raise error("E_UNSUPPORTED", "unsupported logical operator #{op}", node)
          end
          require_type(node.node("lhs"), XType::Bool)
          require_type(node.node("rhs"), XType::Bool)
          XType::Bool
        when "ComparisonExpression"
          ops = node.list("ops")
          rhs = node.nodes("rhs")
          unless ops.size == 1 && rhs.size == 1
            raise error("E_UNSUPPORTED", "comparison chains are not in the active profile", node)
          end
          op_value = ops.first.as?(XSymbol)
          unless op_value
            raise error("E_UNSUPPORTED", "comparison operator is not a symbol", node)
          end
          op = op_value.name
          lhs_type = infer(node.node("lhs"))
          rhs_type = infer(rhs.first)
          case op
          when "Equal", "NotEqual"
            unless lhs_type == rhs_type && {XType::Int, XType::Bool}.includes?(lhs_type)
              raise error("E_TYPE",
                "equality requires matching Int or Bool operands", node)
            end
          when "LessThan", "LessEqual", "GreaterThan", "GreaterEqual"
            require_equals(lhs_type, XType::Int, node.node("lhs"))
            require_equals(rhs_type, XType::Int, rhs.first)
          else
            raise error("E_UNSUPPORTED", "unsupported comparison #{op}", node)
          end
          XType::Bool
        else
          raise error("E_UNSUPPORTED", "unsupported expression #{node.kind}", node)
        end
        @types[node.id] = type
        type
      end

      private def datatype_type(node : AstNode) : XType
        unless node.kind == "PrimitiveType"
          raise error("E_UNSUPPORTED", "only primitive type annotations are active", node)
        end
        case node.symbol("ty")
        when "Integer" then XType::Int
        when "Boolean" then XType::Bool
        else
          raise error("E_UNSUPPORTED", "unsupported primitive type", node)
        end
      end

      private def require_type(node : AstNode, expected : XType) : Nil
        actual = infer(node)
        require_equals(actual, expected, node)
      end

      private def require_equals(actual : XType, expected : XType, node : AstNode) : Nil
        return if actual == expected
        raise error("E_TYPE", "expected #{expected.display}, found #{actual.display}", node)
      end

      private def lookup(name : String) : BindingInfo?
        @scopes.reverse_each do |scope|
          if info = scope[name]?
            return info
          end
        end
        nil
      end

      private def error(code : String, message : String, node : AstNode) : XenuError
        XenuError.new(code, message, node.location)
      end

      private def error(code : String, message : String, span : Span) : XenuError
        XenuError.new(code, message, span)
      end

      private def error_span(code : String, message : String, span : Span?) : XenuError
        XenuError.new(code, message, span)
      end
    end
  end
end
