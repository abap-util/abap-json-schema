CLASS ltcl_val DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS resources FOR TESTING.
    METHODS resources_not_in_enum FOR TESTING.
    METHODS type FOR TESTING.
    METHODS type_integer FOR TESTING.
    METHODS enum_const FOR TESTING.
    METHODS numbers FOR TESTING.
    METHODS strings FOR TESTING.
    METHODS pattern FOR TESTING.
    METHODS arrays FOR TESTING.
    METHODS objects FOR TESTING.
    METHODS wrong_schema FOR TESTING.
    METHODS properties FOR TESTING.
    METHODS pattern_properties FOR TESTING.
    METHODS additional_properties FOR TESTING.
    METHODS property_names FOR TESTING.
    METHODS items FOR TESTING.
    METHODS contains FOR TESTING.
    METHODS all_of FOR TESTING.
    METHODS any_of FOR TESTING.
    METHODS one_of FOR TESTING.
    METHODS not FOR TESTING.
    METHODS if_then_else FOR TESTING.
    METHODS nested_locations FOR TESTING.

    "! The errors of a document against a schema
    METHODS errors
      IMPORTING
        !schema       TYPE string
        json          TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_jsch_result=>ty_t_error.

    METHODS assert_valid
      IMPORTING
        !schema TYPE string
        json    TYPE string.

    "! One error, at these locations
    METHODS assert_error
      IMPORTING
        !schema           TYPE string
        json              TYPE string
        keyword_location  TYPE string
        instance_location TYPE string DEFAULT ``.

ENDCLASS.


CLASS ltcl_val IMPLEMENTATION.

  METHOD errors.

    DATA(lo_val) = NEW zabaputil_cl_util_jsch_val( zabaputil_cl_util_jsch_json=>parse( schema ) ).
    result = lo_val->validate( zabaputil_cl_util_jsch_json=>parse( json ) ).

  ENDMETHOD.

  METHOD assert_valid.

    DATA(lt_error) = errors( schema = schema
                             json   = json ).
    cl_abap_unit_assert=>assert_initial( act = lt_error
                                         msg = |{ json } against { schema }| ).

  ENDMETHOD.

  METHOD assert_error.

    DATA(lt_error) = errors( schema = schema
                             json   = json ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_error )
                                        msg = |{ json } against { schema }| ).
    DATA(ls_error) = lt_error[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = keyword_location
                                        act = ls_error-keyword_location
                                        msg = |{ json } against { schema }| ).
    cl_abap_unit_assert=>assert_equals( exp = instance_location
                                        act = ls_error-instance_location
                                        msg = |{ json } against { schema }| ).
    cl_abap_unit_assert=>assert_not_initial( ls_error-message ).

  ENDMETHOD.

  METHOD resources.

    " one statement per line: the downport writes the operands of && on
    " one line, longer than the 255 characters 7.02 takes
    DATA(lv_schema) = `{"$id":"https://example.com/schemas/customer.json",`.
    lv_schema = lv_schema && ` "$defs":{"address":{"$id":"address.json",`.
    lv_schema = lv_schema && `                     "properties":{"city":{"$id":"/city.json"}}},`.
    lv_schema = lv_schema && `          "tag":{"$id":"urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed"}}}`.
    DATA(lo_val) = NEW zabaputil_cl_util_jsch_val( zabaputil_cl_util_jsch_json=>parse( lv_schema ) ).

    DATA(lt_resource) = lo_val->resources( ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_resource ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_resource[ uri = `https://example.com/schemas/customer.json` ]-node ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `https://example.com/schemas/address.json` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `https://example.com/city.json` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed` ] ) ) ).

  ENDMETHOD.

  METHOD resources_not_in_enum.

    " a $id inside enum, const or an unknown keyword is data, no identifier
    DATA(lo_val) = NEW zabaputil_cl_util_jsch_val( zabaputil_cl_util_jsch_json=>parse(
      `{"enum":[{"$id":"https://example.com/a.json"}],"x-acme":{"$id":"https://example.com/b.json"}}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_val->resources( ) ) ).

  ENDMETHOD.

  METHOD type.

    assert_valid( schema = `{"type":"string"}`
                  json   = `"ACME GmbH"` ).
    assert_error( schema           = `{"type":"string"}`
                  json             = `1`
                  keyword_location = `/type` ).
    assert_valid( schema = `{"type":["null","object"]}`
                  json   = `null` ).
    assert_error( schema           = `{"type":["null","object"]}`
                  json             = `[]`
                  keyword_location = `/type` ).
    assert_valid( schema = `{"type":"boolean"}`
                  json   = `false` ).
    assert_error( schema           = `{"type":"number"}`
                  json             = `"1"`
                  keyword_location = `/type` ).

  ENDMETHOD.

  METHOD type_integer.

    assert_valid( schema = `{"type":"integer"}`
                  json   = `1.0` ).
    assert_valid( schema = `{"type":"integer"}`
                  json   = `12345678910111213141516171819202122232425262728293031` ).
    assert_error( schema           = `{"type":"integer"}`
                  json             = `1.5`
                  keyword_location = `/type` ).
    assert_valid( schema = `{"type":"number"}`
                  json   = `1` ).

  ENDMETHOD.

  METHOD enum_const.

    assert_valid( schema = `{"const":{"a":[1,2],"b":null}}`
                  json   = `{"b":null,"a":[1.0,2]}` ).
    assert_error( schema           = `{"const":{"a":[1,2]}}`
                  json             = `{"a":[2,1]}`
                  keyword_location = `/const` ).
    assert_error( schema           = `{"const":1}`
                  json             = `true`
                  keyword_location = `/const` ).
    assert_valid( schema = `{"enum":["ACME GmbH","Example AG",0]}`
                  json   = `-0` ).
    assert_error( schema           = `{"enum":["ACME GmbH","Example AG"]}`
                  json             = `"Example GmbH"`
                  keyword_location = `/enum` ).
    assert_error( schema           = `{"enum":[false]}`
                  json             = `0`
                  keyword_location = `/enum` ).

  ENDMETHOD.

  METHOD numbers.

    assert_valid( schema = `{"multipleOf":0.0001,"minimum":0,"maximum":1}`
                  json   = `0.0075` ).
    assert_error( schema           = `{"multipleOf":0.0001}`
                  json             = `0.00751`
                  keyword_location = `/multipleOf` ).
    assert_error( schema           = `{"multipleOf":0.123456789}`
                  json             = `1e308`
                  keyword_location = `/multipleOf` ).
    assert_valid( schema = `{"maximum":3}`
                  json   = `3.0` ).
    assert_error( schema           = `{"maximum":3}`
                  json             = `3.000001`
                  keyword_location = `/maximum` ).
    assert_error( schema           = `{"exclusiveMaximum":3}`
                  json             = `3`
                  keyword_location = `/exclusiveMaximum` ).
    assert_error( schema           = `{"minimum":-2}`
                  json             = `-2.0001`
                  keyword_location = `/minimum` ).
    assert_error( schema           = `{"exclusiveMinimum":0}`
                  json             = `0`
                  keyword_location = `/exclusiveMinimum` ).
    " other kinds are not checked
    assert_valid( schema = `{"minimum":5}`
                  json   = `"1"` ).

  ENDMETHOD.

  METHOD strings.

    assert_valid( schema = `{"minLength":2,"maxLength":3}`
                  json   = `"abc"` ).
    assert_error( schema           = `{"maxLength":3}`
                  json             = `"abcd"`
                  keyword_location = `/maxLength` ).
    assert_error( schema           = `{"minLength":2}`
                  json             = `"a"`
                  keyword_location = `/minLength` ).
    " one code point beyond U+FFFF is one character
    assert_error( schema           = `{"minLength":2}`
                  json             = `"\ud83d\ude00"`
                  keyword_location = `/minLength` ).
    assert_valid( schema = `{"maxLength":2.0}`
                  json   = `"ab"` ).

  ENDMETHOD.

  METHOD pattern.

    assert_valid( schema = `{"pattern":"^DE[0-9]{9}$"}`
                  json   = `"DE123456789"` ).
    assert_error( schema           = `{"pattern":"^DE[0-9]{9}$"}`
                  json             = `"DE12345"`
                  keyword_location = `/pattern` ).
    " found anywhere, not matched as a whole
    assert_valid( schema = `{"pattern":"GmbH"}`
                  json   = `"ACME GmbH"` ).
    " a pattern that cannot be evaluated fails the keyword
    assert_error( schema           = `{"pattern":"(a"}`
                  json             = `"a"`
                  keyword_location = `/pattern` ).

  ENDMETHOD.

  METHOD arrays.

    assert_valid( schema = `{"minItems":1,"maxItems":2,"uniqueItems":true}`
                  json   = `[1,"1"]` ).
    assert_error( schema           = `{"maxItems":2}`
                  json             = `[1,2,3]`
                  keyword_location = `/maxItems` ).
    assert_error( schema           = `{"minItems":1}`
                  json             = `[]`
                  keyword_location = `/minItems` ).
    assert_error( schema           = `{"uniqueItems":true}`
                  json             = `[{"a":1,"b":2},{"b":2,"a":1.0}]`
                  keyword_location = `/uniqueItems` ).
    assert_valid( schema = `{"uniqueItems":false}`
                  json   = `[1,1]` ).
    assert_valid( schema = `{"uniqueItems":true}`
                  json   = `[0,false,[0],[false]]` ).

  ENDMETHOD.

  METHOD objects.

    assert_valid( schema = `{"required":["name"],"minProperties":1,"maxProperties":2}`
                  json   = `{"name":"ACME GmbH"}` ).
    assert_error( schema           = `{"required":["name","city"]}`
                  json             = `{"name":"ACME GmbH","street":null}`
                  keyword_location = `/required` ).
    assert_error( schema           = `{"maxProperties":1}`
                  json             = `{"a":1,"b":2}`
                  keyword_location = `/maxProperties` ).
    assert_error( schema           = `{"minProperties":1}`
                  json             = `{}`
                  keyword_location = `/minProperties` ).
    " a member with the value null is there
    assert_valid( schema = `{"required":["city"]}`
                  json   = `{"city":null}` ).

  ENDMETHOD.

  METHOD wrong_schema.

    TRY.
        errors( schema = `{"maxLength":-1}`
                json   = `"a"` ).
        cl_abap_unit_assert=>fail( `maxLength -1 was taken` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.
    TRY.
        errors( schema = `{"type":5}`
                json   = `"a"` ).
        cl_abap_unit_assert=>fail( `type 5 was taken` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD properties.

    assert_valid( schema = `{"properties":{"name":{"type":"string"},"age":{"type":"integer"}}}`
                  json   = `{"name":"ACME GmbH","city":1}` ).
    assert_error( schema            = `{"properties":{"name":{"type":"string"}}}`
                  json              = `{"name":1}`
                  keyword_location  = `/properties/name/type`
                  instance_location = `/name` ).
    " a name with ~ and / in both locations
    assert_error( schema            = `{"properties":{"a/b~c":false}}`
                  json              = `{"a/b~c":1}`
                  keyword_location  = `/properties/a~1b~0c`
                  instance_location = `/a~1b~0c` ).

  ENDMETHOD.

  METHOD pattern_properties.

    assert_valid( schema = `{"patternProperties":{"^x-":{"type":"string"}}}`
                  json   = `{"x-acme":"a","name":1}` ).
    assert_error( schema            = `{"patternProperties":{"^x-":{"type":"string"}}}`
                  json              = `{"x-acme":1}`
                  keyword_location  = `/patternProperties/^x-/type`
                  instance_location = `/x-acme` ).

  ENDMETHOD.

  METHOD additional_properties.

    DATA(lv_schema) = `{"properties":{"name":{}},"patternProperties":{"^x-":{}},"additionalProperties":false}`.
    assert_valid( schema = lv_schema
                  json   = `{"name":"ACME GmbH","x-id":1}` ).
    assert_error( schema            = lv_schema
                  json              = `{"name":"ACME GmbH","city":"Berlin"}`
                  keyword_location  = `/additionalProperties`
                  instance_location = `/city` ).
    assert_error( schema            = `{"additionalProperties":{"type":"number"}}`
                  json              = `{"a":1,"b":"2"}`
                  keyword_location  = `/additionalProperties/type`
                  instance_location = `/b` ).

  ENDMETHOD.

  METHOD property_names.

    assert_valid( schema = `{"propertyNames":{"maxLength":3}}`
                  json   = `{"abc":1,"de":2}` ).
    assert_error( schema            = `{"propertyNames":{"maxLength":3}}`
                  json              = `{"abc":1,"defg":2}`
                  keyword_location  = `/propertyNames/maxLength`
                  instance_location = `/defg` ).

  ENDMETHOD.

  METHOD items.

    DATA(lv_schema) = `{"prefixItems":[{"type":"string"},{"type":"number"}],"items":{"type":"boolean"}}`.
    assert_valid( schema = lv_schema
                  json   = `["a",1,true,false]` ).
    assert_valid( schema = lv_schema
                  json   = `["a"]` ).
    assert_error( schema            = lv_schema
                  json              = `["a","b"]`
                  keyword_location  = `/prefixItems/1/type`
                  instance_location = `/1` ).
    assert_error( schema            = lv_schema
                  json              = `["a",1,true,null]`
                  keyword_location  = `/items/type`
                  instance_location = `/3` ).
    assert_error( schema            = `{"prefixItems":[{}],"items":false}`
                  json              = `[1,2]`
                  keyword_location  = `/items`
                  instance_location = `/1` ).

  ENDMETHOD.

  METHOD contains.

    assert_valid( schema = `{"contains":{"type":"integer"}}`
                  json   = `["a",1]` ).
    assert_error( schema           = `{"contains":{"type":"integer"}}`
                  json             = `["a","b"]`
                  keyword_location = `/contains` ).
    assert_error( schema           = `{"contains":{"type":"integer"},"minContains":2}`
                  json             = `["a",1]`
                  keyword_location = `/minContains` ).
    assert_error( schema           = `{"contains":{"type":"integer"},"maxContains":1}`
                  json             = `[1,2]`
                  keyword_location = `/maxContains` ).
    assert_valid( schema = `{"contains":{"type":"integer"},"minContains":0}`
                  json   = `[]` ).
    " minContains alone does nothing
    assert_valid( schema = `{"minContains":2}`
                  json   = `[]` ).

  ENDMETHOD.

  METHOD all_of.

    DATA(lv_schema) = `{"allOf":[{"type":"string"},{"maxLength":3}]}`.
    assert_valid( schema = lv_schema
                  json   = `"abc"` ).
    assert_error( schema           = lv_schema
                  json             = `"abcd"`
                  keyword_location = `/allOf/1/maxLength` ).

  ENDMETHOD.

  METHOD any_of.

    DATA(lv_schema) = `{"anyOf":[{"type":"string"},{"minimum":2}]}`.
    assert_valid( schema = lv_schema
                  json   = `"a"` ).
    assert_valid( schema = lv_schema
                  json   = `3` ).

    " the keyword fails, with the errors of every subschema after it
    DATA(lt_error) = errors( schema = lv_schema
                             json   = `1` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_error ) ).
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf`
                                        act = lt_error[ 1 ]-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf/0/type`
                                        act = lt_error[ 2 ]-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf/1/minimum`
                                        act = lt_error[ 3 ]-keyword_location ).

  ENDMETHOD.

  METHOD one_of.

    DATA(lv_schema) = `{"oneOf":[{"type":"integer"},{"minimum":2}]}`.
    assert_valid( schema = lv_schema
                  json   = `1` ).
    assert_valid( schema = lv_schema
                  json   = `2.5` ).
    assert_error( schema           = lv_schema
                  json             = `3`
                  keyword_location = `/oneOf` ).
    DATA(lt_error) = errors( schema = lv_schema
                             json   = `1.5` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_error ) ).

  ENDMETHOD.

  METHOD not.

    assert_valid( schema = `{"not":{"type":"string"}}`
                  json   = `1` ).
    assert_error( schema           = `{"not":{"type":"string"}}`
                  json             = `"a"`
                  keyword_location = `/not` ).

  ENDMETHOD.

  METHOD if_then_else.

    DATA(lv_schema) = `{"if":{"properties":{"country":{"const":"DE"}}},` &&
                      ` "then":{"required":["vat_id"]},"else":{"required":["tax_id"]}}`.
    assert_valid( schema = lv_schema
                  json   = `{"country":"DE","vat_id":"DE123456789"}` ).
    assert_error( schema           = lv_schema
                  json             = `{"country":"DE"}`
                  keyword_location = `/then/required` ).
    assert_error( schema           = lv_schema
                  json             = `{"country":"AT"}`
                  keyword_location = `/else/required` ).
    " then and else without if do nothing
    assert_valid( schema = `{"then":false,"else":false}`
                  json   = `1` ).

  ENDMETHOD.

  METHOD nested_locations.

    DATA(lv_schema) = `{"properties":{"t_line":{"items":{"properties":{"quantity":{"exclusiveMinimum":0}}}}}}`.
    assert_error( schema            = lv_schema
                  json              = `{"t_line":[{"quantity":1},{"quantity":0}]}`
                  keyword_location  = `/properties/t_line/items/properties/quantity/exclusiveMinimum`
                  instance_location = `/t_line/1/quantity` ).

  ENDMETHOD.

ENDCLASS.
