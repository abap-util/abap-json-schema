CLASS ltcl_jsch DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS product FOR TESTING.
    METHODS boolean_schemas FOR TESTING.
    METHODS empty_schema FOR TESTING.
    METHODS invalid_schema FOR TESTING.
    METHODS invalid_document FOR TESTING.
    METHODS dialect FOR TESTING.
    METHODS readme_example FOR TESTING.

ENDCLASS.


CLASS ltcl_jsch IMPLEMENTATION.

  METHOD product.

    cl_abap_unit_assert=>assert_equals( exp = `abap-json-schema`
                                        act = zabaputil_cl_util_jsch=>product ).

  ENDMETHOD.

  METHOD boolean_schemas.
    DATA lo_result TYPE REF TO zabaputil_cl_util_jsch_result.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_error LIKE LINE OF lt_error.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_error.
    DATA temp2 LIKE sy-tabix.

    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch=>create( `true` )->is_valid( `{"name":"ACME GmbH"}` ) ).

    lo_result = zabaputil_cl_util_jsch=>create( `false` )->validate( `null` ).
    cl_abap_unit_assert=>assert_false( lo_result->is_valid( ) ).
    lt_error = lo_result->errors( ).
    temp2 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_error = <temp1>.
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = ls_error-instance_location ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = ls_error-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `#`
                                        act = ls_error-absolute_keyword_location ).

  ENDMETHOD.

  METHOD empty_schema.

    DATA lo_schema TYPE REF TO zabaputil_cl_util_jsch.
    lo_schema = zabaputil_cl_util_jsch=>create( `{}` ).
    cl_abap_unit_assert=>assert_true( lo_schema->is_valid( `1` ) ).
    cl_abap_unit_assert=>assert_true( lo_schema->is_valid( `[1,"a",null,{"b":false}]` ) ).

    " unknown keywords are ignored
    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch=>create( `{"x-acme":42}` )->is_valid( `"ACME GmbH"` ) ).

  ENDMETHOD.

  METHOD invalid_schema.

    TRY.
        zabaputil_cl_util_jsch=>create( `{"type":` ).
        cl_abap_unit_assert=>fail( `a schema that is no JSON was read` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.
    TRY.
        zabaputil_cl_util_jsch=>create( `42` ).
        cl_abap_unit_assert=>fail( `a number was taken as a schema` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD invalid_document.

    TRY.
        zabaputil_cl_util_jsch=>create( `{}` )->validate( `{"name":}` ).
        cl_abap_unit_assert=>fail( `a document that is no JSON was validated` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD dialect.

    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch=>create(
      `{"$schema":"https://json-schema.org/draft/2020-12/schema#"}` )->is_valid( `1` ) ).

    TRY.
        zabaputil_cl_util_jsch=>create( `{"$schema":"https://example.com/my-dialect"}` ).
        cl_abap_unit_assert=>fail( `an unknown dialect was taken` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.
    TRY.
        zabaputil_cl_util_jsch=>create( schema  = `{}`
                                        dialect = `https://example.com/my-dialect` ).
        cl_abap_unit_assert=>fail( `an unknown dialect was taken` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD readme_example.

    " compile the schema once
    DATA lo_schema TYPE REF TO zabaputil_cl_util_jsch.
    DATA lo_result TYPE REF TO zabaputil_cl_util_jsch_result.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_error LIKE LINE OF lt_error.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_error.
    DATA temp4 LIKE sy-tabix.
    lo_schema = zabaputil_cl_util_jsch=>create(
      `{"type":"object","required":["name","vat_id"],` &&
      ` "properties":{"name":{"type":"string","minLength":1},` &&
      `              "vat_id":{"type":"string","pattern":"^DE[0-9]{9}$"}}}` ).

    " validate a document
    lo_result = lo_schema->validate( `{"name":"ACME GmbH","vat_id":"DE12345"}` ).

    cl_abap_unit_assert=>assert_false( lo_result->is_valid( ) ).
    lt_error = lo_result->errors( ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_error ) ).
    temp4 = sy-tabix.
    READ TABLE lt_error INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_error = <temp3>.
    cl_abap_unit_assert=>assert_equals( exp = `/vat_id`
                                        act = ls_error-instance_location ).
    cl_abap_unit_assert=>assert_equals( exp = `/properties/vat_id/pattern`
                                        act = ls_error-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `does not match the pattern ^DE[0-9]{9}$`
                                        act = ls_error-message ).

    cl_abap_unit_assert=>assert_true( lo_schema->is_valid( `{"name":"ACME GmbH","vat_id":"DE123456789"}` ) ).

  ENDMETHOD.

ENDCLASS.
