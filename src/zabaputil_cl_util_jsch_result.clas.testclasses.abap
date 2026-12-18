CLASS ltcl_result DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS valid FOR TESTING.
    METHODS invalid FOR TESTING.

ENDCLASS.


CLASS ltcl_result IMPLEMENTATION.

  METHOD valid.

    DATA(lo_result) = NEW zabaputil_cl_util_jsch_result( ).
    cl_abap_unit_assert=>assert_true( lo_result->is_valid( ) ).
    cl_abap_unit_assert=>assert_initial( lo_result->errors( ) ).
    cl_abap_unit_assert=>assert_initial( lo_result->messages( ) ).

  ENDMETHOD.

  METHOD invalid.

    DATA(lo_result) = NEW zabaputil_cl_util_jsch_result( VALUE #(
      ( instance_location = `/vat_id`
        keyword_location  = `/properties/vat_id/pattern`
        keyword           = `pattern`
        message           = `does not match the pattern ^DE[0-9]{9}$` )
      ( instance_location = ``
        keyword_location  = `/required`
        keyword           = `required`
        message           = `the required property name is missing` ) ) ).

    cl_abap_unit_assert=>assert_false( lo_result->is_valid( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_result->errors( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table(
                                          ( `/vat_id (/properties/vat_id/pattern): does not match the pattern ^DE[0-9]{9}$` )
                                          ( `/ (/required): the required property name is missing` ) )
                                        act = lo_result->messages( ) ).

  ENDMETHOD.

ENDCLASS.
