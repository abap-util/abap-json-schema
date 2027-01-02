CLASS ltcl_json DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS scalars FOR TESTING.
    METHODS object FOR TESTING.
    METHODS nested FOR TESTING.
    METHODS escapes FOR TESTING.
    METHODS surrogates FOR TESTING.
    METHODS numbers FOR TESTING.
    METHODS pointer FOR TESTING.
    METHODS resolve FOR TESTING.
    METHODS serialize FOR TESTING.
    METHODS invalid FOR TESTING.
    METHODS duplicate FOR TESTING.

    METHODS assert_invalid
      IMPORTING
        json   TYPE string
        offset TYPE i.

ENDCLASS.


CLASS ltcl_json IMPLEMENTATION.

  METHOD scalars.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( ` "ACME GmbH" ` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-string
                                        act = lo_doc->kind( 1 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = lo_doc->value( 1 ) ).

    lo_doc = zabaputil_cl_util_jsch_json=>parse( `true` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-boolean
                                        act = lo_doc->kind( 1 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `true`
                                        act = lo_doc->value( 1 ) ).

    lo_doc = zabaputil_cl_util_jsch_json=>parse( `false` ).
    cl_abap_unit_assert=>assert_equals( exp = `false`
                                        act = lo_doc->value( 1 ) ).

    lo_doc = zabaputil_cl_util_jsch_json=>parse( `null` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-null
                                        act = lo_doc->kind( 1 ) ).

    lo_doc = zabaputil_cl_util_jsch_json=>parse( `""` ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = lo_doc->value( 1 ) ).

    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = lo_doc->kind( 2 ) ).

  ENDMETHOD.

  METHOD object.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    DATA lv_city TYPE i.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lo_doc->mt_node.
    DATA temp2 LIKE sy-tabix.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `{"name":"Example AG","city":null,"open":false}` ).

    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-object
                                        act = lo_doc->kind( 1 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_doc->children( 1 ) ) ).

    lv_city = lo_doc->member( id          = 1
                                    member_name = `city` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-null
                                        act = lo_doc->kind( lv_city ) ).
    temp2 = sy-tabix.
    READ TABLE lo_doc->mt_node INDEX lv_city ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = <temp1>-position ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lo_doc->member( id          = 1
                                                              member_name = `street` ) ).

    lo_doc = zabaputil_cl_util_jsch_json=>parse( `{}` ).
    cl_abap_unit_assert=>assert_initial( lo_doc->children( 1 ) ).
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `[ ]` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-array
                                        act = lo_doc->kind( 1 ) ).
    cl_abap_unit_assert=>assert_initial( lo_doc->children( 1 ) ).

  ENDMETHOD.

  METHOD nested.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    DATA lv_items TYPE i.
    DATA lt_item TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lo_doc->mt_node.
    DATA temp4 LIKE sy-tabix.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_item.
    DATA temp2 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lo_doc->mt_node.
    DATA temp6 LIKE sy-tabix.
    FIELD-SYMBOLS <temp4> LIKE LINE OF lt_item.
    DATA temp5 LIKE sy-tabix.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_item.
    DATA temp8 LIKE sy-tabix.
    lo_doc = zabaputil_cl_util_jsch_json=>parse(
      |\{ "items" : [ 1, [ 2, \{ "a" : [ ] \} ], "x" ] ,\n\t"b": \{ "c": \{\} \} \}| ).

    lv_items = lo_doc->member( id          = 1
                                     member_name = `items` ).
    lt_item = lo_doc->children( lv_items ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    temp4 = sy-tabix.
    temp2 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    READ TABLE lo_doc->mt_node INDEX <temp1> ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = <temp3>-position ).
    temp6 = sy-tabix.
    temp5 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp4>.
    sy-tabix = temp5.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    READ TABLE lo_doc->mt_node INDEX <temp4> ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = lv_items
                                        act = <temp5>-parent ).
    temp8 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `x`
                                        act = lo_doc->value( <temp7> ) ).

  ENDMETHOD.

  METHOD escapes.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `"a\"b\\c\/d\u0041\u00e9\u20ac"` ).
    cl_abap_unit_assert=>assert_equals( exp = `a"b\c/dAé€`
                                        act = lo_doc->value( 1 ) ).

    " the control escapes give the characters - written back by escape( )
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `"\b\f\n\r\t\u0001"` ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = strlen( lo_doc->value( 1 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `"\u0008\u000c\n\r\t\u0001"`
                                        act = zabaputil_cl_util_jsch_json=>escape( lo_doc->value( 1 ) ) ).

  ENDMETHOD.

  METHOD surrogates.

    " a character beyond U+FFFF: two UTF-16 units, as the escape pair says
    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `"\ud83d\ude00"` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>char_by_code_point( 128512 )
                                        act = lo_doc->value( 1 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zabaputil_cl_util_jsch_context=>c_get_codepoints(
                                                         lo_doc->value( 1 ) ) ) ).

    " the same character unescaped
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `"` && zabaputil_cl_util_jsch_json=>char_by_code_point( 128512 ) && `"` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>char_by_code_point( 128512 )
                                        act = lo_doc->value( 1 ) ).

    " a surrogate alone
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `"\ud83dx"` ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>char_by_code_point( 65533 ) && `x`
                                        act = lo_doc->value( 1 ) ).

  ENDMETHOD.

  METHOD numbers.

    " exactly as written - nothing converted
    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    DATA lt_item TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    FIELD-SYMBOLS <temp9> LIKE LINE OF lt_item.
    DATA temp10 LIKE sy-tabix.
    FIELD-SYMBOLS <temp11> LIKE LINE OF lt_item.
    DATA temp12 LIKE sy-tabix.
    FIELD-SYMBOLS <temp13> LIKE LINE OF lt_item.
    DATA temp14 LIKE sy-tabix.
    FIELD-SYMBOLS <temp15> LIKE LINE OF lt_item.
    DATA temp16 LIKE sy-tabix.
    FIELD-SYMBOLS <temp17> LIKE LINE OF lt_item.
    DATA temp18 LIKE sy-tabix.
    FIELD-SYMBOLS <temp19> LIKE LINE OF lt_item.
    DATA temp20 LIKE sy-tabix.
    lo_doc = zabaputil_cl_util_jsch_json=>parse(
      `[0, -0, 1.0, 1e308, -2.5E-3, 12345678910111213141516171819202122232425262728293031]` ).
    lt_item = lo_doc->children( 1 ).
    temp10 = sy-tabix.
    READ TABLE lt_item INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_json=>c_kind-number
                                        act = lo_doc->kind( <temp9> ) ).
    temp12 = sy-tabix.
    READ TABLE lt_item INDEX 2 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `-0`
                                        act = lo_doc->value( <temp11> ) ).
    temp14 = sy-tabix.
    READ TABLE lt_item INDEX 3 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `1.0`
                                        act = lo_doc->value( <temp13> ) ).
    temp16 = sy-tabix.
    READ TABLE lt_item INDEX 4 ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `1e308`
                                        act = lo_doc->value( <temp15> ) ).
    temp18 = sy-tabix.
    READ TABLE lt_item INDEX 5 ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `-2.5E-3`
                                        act = lo_doc->value( <temp17> ) ).
    temp20 = sy-tabix.
    READ TABLE lt_item INDEX 6 ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `12345678910111213141516171819202122232425262728293031`
                                        act = lo_doc->value( <temp19> ) ).

  ENDMETHOD.

  METHOD pointer.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    DATA lv_id TYPE i.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `{"a/b":{"m~n":[true, {"":1}]}}` ).

    lv_id = lo_doc->resolve( `/a~1b/m~0n/1/` ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lo_doc->value( lv_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = `/a~1b/m~0n/1/`
                                        act = lo_doc->pointer( lv_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = lo_doc->pointer( 1 ) ).

  ENDMETHOD.

  METHOD resolve.

    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `{"a":[10,20,30],"b":{"c":true}}` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lo_doc->resolve( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `30`
                                        act = lo_doc->value( lo_doc->resolve( `/a/2` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lo_doc->resolve( `/a/3` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lo_doc->resolve( `/a/01` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lo_doc->resolve( `/a/-` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lo_doc->resolve( `a` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `true`
                                        act = lo_doc->value( lo_doc->resolve( pointer = `/c`
                                                                              from    = lo_doc->resolve( `/b` ) ) ) ).

  ENDMETHOD.

  METHOD serialize.

    DATA lv_json TYPE string.
    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.
    lv_json = `{"a":[1,2.50,{"b":null}],"c":"x\"y","d":{},"e":[],"f":false}`.
    lo_doc = zabaputil_cl_util_jsch_json=>parse( |\{ "a" : [ 1 , 2.50, \{ "b": null \} ], "c": "x\\"y", "d":\{\}, "e":[], "f":false \}| ).
    cl_abap_unit_assert=>assert_equals( exp = lv_json
                                        act = lo_doc->serialize( ) ).

  ENDMETHOD.

  METHOD invalid.

    assert_invalid( json   = ``
                    offset = 0 ).
    assert_invalid( json   = `{"a":1,}`
                    offset = 7 ).
    assert_invalid( json   = `[1 2]`
                    offset = 3 ).
    assert_invalid( json   = `{"a" 1}`
                    offset = 5 ).
    assert_invalid( json   = `{a:1}`
                    offset = 1 ).
    assert_invalid( json   = `01`
                    offset = 1 ).
    assert_invalid( json   = `1.`
                    offset = 2 ).
    assert_invalid( json   = `-`
                    offset = 1 ).
    assert_invalid( json   = `1e+`
                    offset = 3 ).
    assert_invalid( json   = `"abc`
                    offset = 4 ).
    assert_invalid( json   = `"\x"`
                    offset = 2 ).
    assert_invalid( json   = `"\u12g4"`
                    offset = 5 ).
    assert_invalid( json   = `tru`
                    offset = 0 ).
    assert_invalid( json   = `[1] [2]`
                    offset = 4 ).
    assert_invalid( json   = `'a'`
                    offset = 0 ).
    assert_invalid( json   = `"a` && zabaputil_cl_util_jsch_context=>cv_char_util_newline && `"`
                    offset = 2 ).

  ENDMETHOD.

  METHOD duplicate.
    DATA lo_doc TYPE REF TO zabaputil_cl_util_jsch_json.

    assert_invalid( json   = `{"a":1,"b":2,"a":3}`
                    offset = 13 ).

    " the same name in two objects is no duplicate
    lo_doc = zabaputil_cl_util_jsch_json=>parse( `{"a":{"a":1}}` ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lo_doc->value( lo_doc->resolve( `/a/a` ) ) ).

  ENDMETHOD.

  METHOD assert_invalid.
        DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.

    TRY.
        zabaputil_cl_util_jsch_json=>parse( json ).
        cl_abap_unit_assert=>fail( |{ json } was read| ).
      CATCH zabaputil_cx_util_jsch_error INTO lx_error.
        cl_abap_unit_assert=>assert_char_cp( exp = |*at offset { offset }|
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
