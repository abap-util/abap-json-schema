CLASS ltcl_jsch DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS product FOR TESTING.
    METHODS boolean_schemas FOR TESTING.
    METHODS empty_schema FOR TESTING.
    METHODS invalid_schema FOR TESTING.
    METHODS invalid_document FOR TESTING.
    METHODS dialect FOR TESTING.

ENDCLASS.


CLASS ltcl_jsch IMPLEMENTATION.

  METHOD product.

    cl_abap_unit_assert=>assert_equals( exp = `abap-json-schema`
                                        act = zabaputil_cl_util_jsch=>product ).

  ENDMETHOD.

  METHOD boolean_schemas.

    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch=>create( `true` )->is_valid( `{"name":"ACME GmbH"}` ) ).

    DATA(lo_result) = zabaputil_cl_util_jsch=>create( `false` )->validate( `null` ).
    cl_abap_unit_assert=>assert_false( lo_result->is_valid( ) ).
    DATA(lt_error) = lo_result->errors( ).
    DATA(ls_error) = lt_error[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = ls_error-instance_location ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = ls_error-keyword_location ).
    cl_abap_unit_assert=>assert_equals( exp = `#`
                                        act = ls_error-absolute_keyword_location ).

  ENDMETHOD.

  METHOD empty_schema.

    DATA(lo_schema) = zabaputil_cl_util_jsch=>create( `{}` ).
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

ENDCLASS.
