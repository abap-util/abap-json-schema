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
    METHODS ref_pointer FOR TESTING.
    METHODS ref_escaped FOR TESTING.
    METHODS ref_by_id FOR TESTING.
    METHODS ref_with_siblings FOR TESTING.
    METHODS ref_recursive FOR TESTING.
    METHODS ref_loop FOR TESTING.
    METHODS ref_missing FOR TESTING.
    METHODS annotations_twice FOR TESTING.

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

    DATA lo_val TYPE REF TO zabaputil_cl_util_jsch_val.
    CREATE OBJECT lo_val TYPE zabaputil_cl_util_jsch_val EXPORTING SCHEMA = zabaputil_cl_util_jsch_json=>parse( schema ).
    result = lo_val->validate( zabaputil_cl_util_jsch_json=>parse( json ) ).

  ENDMETHOD.

  METHOD assert_valid.

    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    lt_error = errors( schema = schema
                             json   = json ).
    cl_abap_unit_assert=>assert_initial( act = lt_error
                                         msg = |{ json } against { schema }| ).

  ENDMETHOD.

  METHOD assert_error.

    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_error LIKE LINE OF lt_error.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_error.
    DATA temp2 LIKE sy-tabix.
    lt_error = errors( schema = schema
                             json   = json ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_error )
                                        msg = |{ json } against { schema }| ).
    temp2 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_error = <temp1>.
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
    DATA lv_schema TYPE string.
    DATA lo_val TYPE REF TO zabaputil_cl_util_jsch_val.
    DATA lt_resource TYPE zabaputil_cl_util_jsch_val=>ty_t_resource.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_resource.
    DATA temp2 LIKE sy-tabix.
    DATA temp1 TYPE xsdboolean.
    DATA temp5 LIKE sy-subrc.
    DATA temp3 TYPE xsdboolean.
    DATA temp6 LIKE sy-subrc.
    DATA temp4 TYPE xsdboolean.
    DATA temp7 LIKE sy-subrc.
    lv_schema = `{"$id":"https://example.com/schemas/customer.json",`.
    lv_schema = lv_schema && ` "$defs":{"address":{"$id":"address.json",`.
    lv_schema = lv_schema && `                     "properties":{"city":{"$id":"/city.json"}}},`.
    lv_schema = lv_schema && `          "tag":{"$id":"urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed"}}}`.
    CREATE OBJECT lo_val TYPE zabaputil_cl_util_jsch_val EXPORTING SCHEMA = zabaputil_cl_util_jsch_json=>parse( lv_schema ).

    lt_resource = lo_val->resources( ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_resource ) ).
    temp2 = sy-tabix.
    READ TABLE lt_resource WITH KEY uri = `https://example.com/schemas/customer.json` ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = <temp1>-node ).
    READ TABLE lt_resource WITH KEY uri = `https://example.com/schemas/address.json` TRANSPORTING NO FIELDS.
    temp5 = sy-subrc.
    temp1 = boolc( temp5 = 0 ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    READ TABLE lt_resource WITH KEY uri = `https://example.com/city.json` TRANSPORTING NO FIELDS.
    temp6 = sy-subrc.
    temp3 = boolc( temp6 = 0 ).
    cl_abap_unit_assert=>assert_true( temp3 ).
    READ TABLE lt_resource WITH KEY uri = `urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed` TRANSPORTING NO FIELDS.
    temp7 = sy-subrc.
    temp4 = boolc( temp7 = 0 ).
    cl_abap_unit_assert=>assert_true( temp4 ).

  ENDMETHOD.

  METHOD resources_not_in_enum.

    " a $id inside enum, const or an unknown keyword is data, no identifier
    DATA lo_val TYPE REF TO zabaputil_cl_util_jsch_val.
    CREATE OBJECT lo_val TYPE zabaputil_cl_util_jsch_val EXPORTING SCHEMA = zabaputil_cl_util_jsch_json=>parse( `{"enum":[{"$id":"https://example.com/a.json"}],"x-acme":{"$id":"https://example.com/b.json"}}` ).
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

    DATA lv_schema TYPE string.
    lv_schema = `{"properties":{"name":{}},"patternProperties":{"^x-":{}},"additionalProperties":false}`.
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
    " a name checked with the schema the object itself is checked with: another
    " value, no loop of references
    assert_valid( schema = `{"$defs":{"a":{"maxLength":3,"propertyNames":{"$ref":"#/$defs/a"}}},"$ref":"#/$defs/a"}`
                  json   = `{"abc":{"long name":1}}` ).
    assert_error( schema            = `{"$defs":{"a":{"maxLength":3,"propertyNames":{"$ref":"#/$defs/a"}}},"$ref":"#/$defs/a"}`
                  json              = `{"abcd":1}`
                  keyword_location  = `/$ref/propertyNames/$ref/maxLength`
                  instance_location = `/abcd` ).

  ENDMETHOD.

  METHOD items.

    DATA lv_schema TYPE string.
    lv_schema = `{"prefixItems":[{"type":"string"},{"type":"number"}],"items":{"type":"boolean"}}`.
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

    DATA lv_schema TYPE string.
    lv_schema = `{"allOf":[{"type":"string"},{"maxLength":3}]}`.
    assert_valid( schema = lv_schema
                  json   = `"abc"` ).
    assert_error( schema           = lv_schema
                  json             = `"abcd"`
                  keyword_location = `/allOf/1/maxLength` ).

  ENDMETHOD.

  METHOD any_of.

    DATA lv_schema TYPE string.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_error.
    DATA temp4 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lt_error.
    DATA temp6 LIKE sy-tabix.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_error.
    DATA temp8 LIKE sy-tabix.
    lv_schema = `{"anyOf":[{"type":"string"},{"minimum":2}]}`.
    assert_valid( schema = lv_schema
                  json   = `"a"` ).
    assert_valid( schema = lv_schema
                  json   = `3` ).

    " the keyword fails, with the errors of every subschema after it
    lt_error = errors( schema = lv_schema
                             json   = `1` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_error ) ).
    temp4 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf`
                                        act = <temp3>-keyword_location ).
    temp6 = sy-tabix.
    READ TABLE lt_error INDEX 2 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf/0/type`
                                        act = <temp5>-keyword_location ).
    temp8 = sy-tabix.
    READ TABLE lt_error INDEX 3 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `/anyOf/1/minimum`
                                        act = <temp7>-keyword_location ).

  ENDMETHOD.

  METHOD one_of.

    DATA lv_schema TYPE string.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    lv_schema = `{"oneOf":[{"type":"integer"},{"minimum":2}]}`.
    assert_valid( schema = lv_schema
                  json   = `1` ).
    assert_valid( schema = lv_schema
                  json   = `2.5` ).
    assert_error( schema           = lv_schema
                  json             = `3`
                  keyword_location = `/oneOf` ).
    lt_error = errors( schema = lv_schema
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

    DATA lv_schema TYPE string.
    lv_schema = `{"if":{"properties":{"country":{"const":"DE"}}},` &&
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

    DATA lv_schema TYPE string.
    lv_schema = `{"properties":{"t_line":{"items":{"properties":{"quantity":{"exclusiveMinimum":0}}}}}}`.
    assert_error( schema            = lv_schema
                  json              = `{"t_line":[{"quantity":1},{"quantity":0}]}`
                  keyword_location  = `/properties/t_line/items/properties/quantity/exclusiveMinimum`
                  instance_location = `/t_line/1/quantity` ).

  ENDMETHOD.

  METHOD ref_pointer.

    DATA lv_schema TYPE string.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_error LIKE LINE OF lt_error.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_error.
    DATA temp4 LIKE sy-tabix.
    lv_schema = `{"$defs":{"name":{"type":"string","minLength":1}},` &&
                      ` "properties":{"name":{"$ref":"#/$defs/name"}}}`.
    assert_valid( schema = lv_schema
                  json   = `{"name":"ACME GmbH"}` ).
    lt_error = errors( schema = lv_schema
                             json   = `{"name":""}` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_error ) ).
    temp4 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_error = <temp3>.
    " the keyword location runs through $ref, the absolute one names the target
    cl_abap_unit_assert=>assert_equals( exp = `/properties/name/$ref/minLength`
                                        act = ls_error-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `#/$defs/name/minLength`
                                        act = ls_error-absolute_keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `/name`
                                        act = ls_error-instance_location ).

    " a pointer into an array, under a keyword that is unknown
    assert_error( schema            = `{"x-list":[{"type":"integer"},{"$ref":"#/x-list/0"}],"prefixItems":[{"$ref":"#/x-list/1"}]}`
                  json              = `["a"]`
                  keyword_location  = `/prefixItems/0/$ref/$ref/type`
                  instance_location = `/0` ).

  ENDMETHOD.

  METHOD ref_escaped.

    DATA lv_schema TYPE string.
    lv_schema = `{"$defs":{"a/b":{"type":"integer"},"c~d":{"type":"integer"},"e%f":{"type":"integer"}},` &&
                      ` "properties":{"x":{"$ref":"#/$defs/a~1b"},"y":{"$ref":"#/$defs/c~0d"},"z":{"$ref":"#/$defs/e%25f"}}}`.
    assert_valid( schema = lv_schema
                  json   = `{"x":1,"y":2,"z":3}` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( errors( schema = lv_schema
                                                             json   = `{"x":"1","y":"2","z":"3"}` ) ) ).

  ENDMETHOD.

  METHOD ref_by_id.

    " an embedded resource by its $id, resolved against the base of the root
    DATA lv_schema TYPE string.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_error LIKE LINE OF lt_error.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lt_error.
    DATA temp6 LIKE sy-tabix.
    lv_schema = `{"$id":"https://example.com/schemas/customer.json",`.
    lv_schema = lv_schema && ` "properties":{"address":{"$ref":"address.json"}},`.
    lv_schema = lv_schema && ` "$defs":{"address":{"$id":"address.json","required":["city"],`.
    lv_schema = lv_schema && `                     "properties":{"zip":{"$ref":"#/$defs/zip"}},`.
    lv_schema = lv_schema && `                     "$defs":{"zip":{"type":"string"}}}}}`.
    assert_valid( schema = lv_schema
                  json   = `{"address":{"city":"Berlin","zip":"10115"}}` ).
    lt_error = errors( schema = lv_schema
                             json   = `{"address":{"city":"Berlin","zip":10115}}` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_error ) ).
    temp6 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_error = <temp5>.
    " #/$defs/zip is resolved inside address.json, not inside the root
    cl_abap_unit_assert=>assert_equals( exp = `https://example.com/schemas/address.json#/$defs/zip/type`
                                        act = ls_error-absolute_keyword_location ).

    " a urn as base URI
    assert_error( schema            = `{"$id":"urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed","$defs":{"a":{"type":"string"}},"properties":{"b":{"$ref":"#/$defs/a"}}}`
                  json              = `{"b":1}`
                  keyword_location  = `/properties/b/$ref/type`
                  instance_location = `/b` ).

  ENDMETHOD.

  METHOD ref_with_siblings.

    " in 2020-12 the keywords next to $ref apply as well
    DATA lv_schema TYPE string.
    lv_schema = `{"$defs":{"s":{"type":"string"}},"$ref":"#/$defs/s","maxLength":2}`.
    assert_valid( schema = lv_schema
                  json   = `"ab"` ).
    assert_error( schema           = lv_schema
                  json             = `"abc"`
                  keyword_location = `/maxLength` ).
    assert_error( schema           = lv_schema
                  json             = `1`
                  keyword_location = `/$ref/type` ).

  ENDMETHOD.

  METHOD ref_recursive.

    " a tree: the reference consumes the document on the way down
    DATA lv_schema TYPE string.
    lv_schema = `{"type":"object","properties":{"name":{"type":"string"},"children":{"type":"array","items":{"$ref":"#"}}}}`.
    assert_valid( schema = lv_schema
                  json   = `{"name":"a","children":[{"name":"b","children":[{"name":"c"}]}]}` ).
    assert_error( schema            = lv_schema
                  json              = `{"name":"a","children":[{"name":"b","children":[{"name":3}]}]}`
                  keyword_location  = `/properties/children/items/$ref/properties/children/items/$ref/properties/name/type`
                  instance_location = `/children/0/children/0/name` ).

  ENDMETHOD.

  METHOD ref_loop.
        DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.

    TRY.
        errors( schema = `{"$defs":{"a":{"$ref":"#/$defs/b"},"b":{"$ref":"#/$defs/a"}},"$ref":"#/$defs/a"}`
                json   = `1` ).
        cl_abap_unit_assert=>fail( `a loop of references was followed` ).
      CATCH zabaputil_cx_util_jsch_error INTO lx_error.
        cl_abap_unit_assert=>assert_char_cp( exp = `*loops*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD ref_missing.

    TRY.
        errors( schema = `{"$ref":"#/$defs/nothing"}`
                json   = `1` ).
        cl_abap_unit_assert=>fail( `a reference to nothing was followed` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.
    TRY.
        errors( schema = `{"$ref":"https://example.com/elsewhere.json"}`
                json   = `1` ).
        cl_abap_unit_assert=>fail( `a reference to an unknown schema was followed` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD annotations_twice.

    " two subschemas that evaluate the same property and the same item
    assert_valid( schema = `{"allOf":[{"properties":{"a":{}},"prefixItems":[{}]},{"properties":{"a":{}},"prefixItems":[{}]}]}`
                  json   = `{"a":1}` ).
    assert_valid( schema = `{"allOf":[{"prefixItems":[{}]},{"prefixItems":[{}]}]}`
                  json   = `[1]` ).

  ENDMETHOD.

ENDCLASS.
