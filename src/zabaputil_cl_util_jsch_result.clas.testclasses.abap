CLASS ltcl_result DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS valid FOR TESTING.
    METHODS invalid FOR TESTING.

ENDCLASS.


CLASS ltcl_result IMPLEMENTATION.

  METHOD valid.

    DATA lo_result TYPE REF TO zabaputil_cl_util_jsch_result.
    CREATE OBJECT lo_result TYPE zabaputil_cl_util_jsch_result.
    cl_abap_unit_assert=>assert_true( lo_result->is_valid( ) ).
    cl_abap_unit_assert=>assert_initial( lo_result->errors( ) ).
    cl_abap_unit_assert=>assert_initial( lo_result->messages( ) ).

  ENDMETHOD.

  METHOD invalid.

    DATA temp1 TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA temp2 LIKE LINE OF temp1.
    DATA lo_result TYPE REF TO zabaputil_cl_util_jsch_result.
    DATA temp3 TYPE string_table.
    CLEAR temp1.
    temp2-instance_location = `/vat_id`.
    temp2-keyword_location = `/properties/vat_id/pattern`.
    temp2-keyword = `pattern`.
    temp2-message = `does not match the pattern ^DE[0-9]{9}$`.
    INSERT temp2 INTO TABLE temp1.
    temp2-instance_location = ``.
    temp2-keyword_location = `/required`.
    temp2-keyword = `required`.
    temp2-message = `the required property name is missing`.
    INSERT temp2 INTO TABLE temp1.
    CREATE OBJECT lo_result TYPE zabaputil_cl_util_jsch_result EXPORTING T_ERROR = temp1.

    cl_abap_unit_assert=>assert_false( lo_result->is_valid( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_result->errors( ) ) ).
    CLEAR temp3.
    INSERT `/vat_id (/properties/vat_id/pattern): does not match the pattern ^DE[0-9]{9}$` INTO TABLE temp3.
    INSERT `/ (/required): the required property name is missing` INTO TABLE temp3.
    cl_abap_unit_assert=>assert_equals( exp = temp3
                                        act = lo_result->messages( ) ).

  ENDMETHOD.

ENDCLASS.
