# frozen_string_literal: true

require "test_helper"

class ModuleTest < Minitest::Test
  def test_free_functions_as_singleton_methods
    parse_index(
      "0" => item("converter", "@yard\nConversion helpers.\n@module\n@rename Converter",
        "module" => {"is_crate" => true, "items" => [1, 2, 3, 4]}),
      "1" => item("convert_xml", "@yard\nConvert XML.\n@def convert(xml)\n@param xml [String]",
        "function" => {"sig" => {"inputs" => [["xml", {}]]}}),
      "2" => item("init", nil, "function" => {}),
      "3" => item("not_a_function", "@yard", "constant" => {}),
      "4" => item("foreign", "@yard", "function" => {}).merge("crate_id" => 1)
    )

    mod = YARD::Registry.at("Converter")
    refute_nil(mod)
    assert_equal(:module, mod.type)
    assert_equal("Conversion helpers.", mod.docstring.to_s)
    method = YARD::Registry.at("Converter.convert")
    refute_nil(method)
    assert_equal("Convert XML.", method.docstring.to_s)
    assert_equal([["xml", nil]], method.parameters)
    assert_equal("xml", method.tag(:param).name)
    assert_equal([method], mod.meths)
  end

  def test_singleton_method_with_receiver_on_nested_class
    parse_index(
      "0:2" => item("parser", "@yard\n@rename Converter::Parser", "module" => {"items" => ["0:3"]}),
      "0:3" => item("build", "@yard", "function" => {"decl" => {"inputs" => [["rb_self", {}]]}}),
      "0:1" => item("converter", "@yard\n@module\n@rename Converter", "module" => {"items" => ["0:2"]})
    )

    klass = YARD::Registry.at("Converter::Parser")
    refute_nil(klass)
    assert_equal(:class, klass.type)
    assert_includes(YARD::Registry.at("Converter").children, klass)
    method = YARD::Registry.at("Converter::Parser.build")
    refute_nil(method)
    refute(method.has_tag?("yard"))
    assert_nil(YARD::Registry.at("Converter::Parser#build"))
    assert_nil(YARD::Registry.at("Converter.build"))
  end

  def test_only_functions_in_tagged_modules_are_exposed
    parse_index(
      "0" => item("helpers", nil, "module" => {"items" => [1]}),
      "1" => item("convert", "@yard", "function" => {}),
      "2" => item("Public", "@yard\n@module", "module" => {"items" => []})
        .merge("attrs" => [{"doc" => "hidden"}])
    )

    assert_equal(["Public"], YARD::Registry.all.map(&:path))
  end

  private

  def parse_index(index)
    YARD::Registry.clear
    YARD::Parser::SourceParser.parse_string(JSON.generate("index" => index), :rustdoc)
  end

  def item(name, docs, inner)
    {
      "name" => name, "docs" => docs, "inner" => inner, "crate_id" => 0, "attrs" => [],
      "span" => {"filename" => __FILE__, "begin" => [1, 0], "end" => [1, 1]}
    }
  end
end
