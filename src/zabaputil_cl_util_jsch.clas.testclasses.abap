CLASS ltcl_jsch DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS product FOR TESTING.

ENDCLASS.


CLASS ltcl_jsch IMPLEMENTATION.

  METHOD product.

    cl_abap_unit_assert=>assert_equals( exp = `abap-json-schema`
                                        act = zabaputil_cl_util_jsch=>product ).

  ENDMETHOD.

ENDCLASS.
