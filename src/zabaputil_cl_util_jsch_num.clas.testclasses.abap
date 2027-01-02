CLASS ltcl_num DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS normalize FOR TESTING.
    METHODS invalid FOR TESTING.
    METHODS compare FOR TESTING.
    METHODS integer FOR TESTING.
    METHODS multiple FOR TESTING.
    METHODS multiple_large FOR TESTING.
    METHODS canonical FOR TESTING.

    METHODS cmp
      IMPORTING
        a             TYPE string
        b             TYPE string
      RETURNING
        VALUE(result) TYPE i.

    METHODS mult
      IMPORTING
        val           TYPE string
        divisor       TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS ltcl_num IMPLEMENTATION.

  METHOD cmp.

    result = zabaputil_cl_util_jsch_num=>compare( a = zabaputil_cl_util_jsch_num=>normalize( a )
                                                  b = zabaputil_cl_util_jsch_num=>normalize( b ) ).

  ENDMETHOD.

  METHOD mult.

    result = zabaputil_cl_util_jsch_num=>is_multiple( val     = zabaputil_cl_util_jsch_num=>normalize( val )
                                                      divisor = zabaputil_cl_util_jsch_num=>normalize( divisor ) ).

  ENDMETHOD.

  METHOD normalize.

    DATA ls_num TYPE zabaputil_cl_util_jsch_num=>ty_s_num.
    ls_num = zabaputil_cl_util_jsch_num=>normalize( `-12.50e3` ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = ls_num-neg ).
    cl_abap_unit_assert=>assert_equals( exp = `125`
                                        act = ls_num-digits ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_num-exp ).

    ls_num = zabaputil_cl_util_jsch_num=>normalize( `0.0075` ).
    cl_abap_unit_assert=>assert_equals( exp = `75`
                                        act = ls_num-digits ).
    cl_abap_unit_assert=>assert_equals( exp = -4
                                        act = ls_num-exp ).

    ls_num = zabaputil_cl_util_jsch_num=>normalize( `1E+2` ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_num-digits ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_num-exp ).

    " zero has no sign
    ls_num = zabaputil_cl_util_jsch_num=>normalize( `-0.000e-5` ).
    cl_abap_unit_assert=>assert_initial( ls_num ).

  ENDMETHOD.

  METHOD invalid.

    DATA lt_text TYPE string_table.

    DATA temp1 TYPE string_table.
    DATA lv_text LIKE LINE OF lt_text.
    CLEAR temp1.
    INSERT `` INTO TABLE temp1.
    INSERT `-` INTO TABLE temp1.
    INSERT `01` INTO TABLE temp1.
    INSERT `1.` INTO TABLE temp1.
    INSERT `.5` INTO TABLE temp1.
    INSERT `1e` INTO TABLE temp1.
    INSERT `1e+` INTO TABLE temp1.
    INSERT `+1` INTO TABLE temp1.
    INSERT `0x10` INTO TABLE temp1.
    INSERT `1e1234567890` INTO TABLE temp1.
    lt_text = temp1.
    LOOP AT lt_text INTO lv_text.
      TRY.
          zabaputil_cl_util_jsch_num=>normalize( lv_text ).
          cl_abap_unit_assert=>fail( |{ lv_text } was read| ).
        CATCH zabaputil_cx_util_jsch_error.
          CONTINUE.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD compare.

    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = cmp( a = `-0`
                                                   b = `0` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = cmp( a = `1.0`
                                                   b = `1` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = cmp( a = `100`
                                                   b = `1e2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = cmp( a = `-1`
                                                   b = `0` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = cmp( a = `-2`
                                                   b = `-1.5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = cmp( a = `10`
                                                   b = `9.99999` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = cmp( a = `0.0001`
                                                   b = `0.001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = cmp( a = `1.5`
                                                   b = `1.45` ) ).
    " beyond decfloat34: one in the last of fifty digits
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = cmp( a = `12345678901234567890123456789012345678901234567891`
                                                   b = `12345678901234567890123456789012345678901234567890` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = cmp( a = `1e400`
                                                   b = `9e399` ) ).

  ENDMETHOD.

  METHOD integer.

    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( `1.0` ) ) ).
    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( `0` ) ) ).
    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( `1.5e1` ) ) ).
    cl_abap_unit_assert=>assert_true( zabaputil_cl_util_jsch_num=>is_integer(
                                          zabaputil_cl_util_jsch_num=>normalize( `-12345678910111213141516171819202122232425262728293031` ) ) ).
    cl_abap_unit_assert=>assert_false( zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( `1.5` ) ) ).
    cl_abap_unit_assert=>assert_false( zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( `1e-1` ) ) ).

  ENDMETHOD.

  METHOD multiple.

    cl_abap_unit_assert=>assert_true( mult( val     = `0.0075`
                                            divisor = `0.0001` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `0.00751`
                                             divisor = `0.0001` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `4.5`
                                            divisor = `1.5` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `35`
                                             divisor = `1.5` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `-10`
                                            divisor = `2` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `0`
                                            divisor = `7` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `7`
                                             divisor = `0` ) ).
    " 10^308 is no multiple of 0.123456789: 123456789 has the factors 3, 3607
    " and 3803 - a double would say it is
    cl_abap_unit_assert=>assert_false( mult( val     = `1e308`
                                             divisor = `0.123456789` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `1e308`
                                            divisor = `0.125` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `12345678910111213141516171819202122232425262728293031`
                                            divisor = `1` ) ).

  ENDMETHOD.

  METHOD multiple_large.

    " a divisor beyond 29 digits takes the long division
    cl_abap_unit_assert=>assert_true( mult( val     = `246913578024691357802469135780246913578`
                                            divisor = `123456789012345678901234567890123456789` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `246913578024691357802469135780246913579`
                                             divisor = `123456789012345678901234567890123456789` ) ).
    " a power of ten of any size is answered at once, not zero by zero
    cl_abap_unit_assert=>assert_false( mult( val     = `1e999999999`
                                             divisor = `7` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `7e999999999`
                                            divisor = `1792` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `1e999999999`
                                             divisor = `123456789012345678901234567890123456789` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `1e29`
                                            divisor = `536870912` ) ).
    cl_abap_unit_assert=>assert_false( mult( val     = `1e28`
                                             divisor = `536870912` ) ).
    cl_abap_unit_assert=>assert_true( mult( val     = `1234567890123456789012345678901234567890e2`
                                            divisor = `123456789012345678901234567890123456789` ) ).

  ENDMETHOD.

  METHOD canonical.

    cl_abap_unit_assert=>assert_equals( exp = `-125e-1`
                                        act = zabaputil_cl_util_jsch_num=>canonical( zabaputil_cl_util_jsch_num=>normalize( `-12.50` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = zabaputil_cl_util_jsch_num=>canonical( zabaputil_cl_util_jsch_num=>normalize( `-0.0` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_cl_util_jsch_num=>canonical( zabaputil_cl_util_jsch_num=>normalize( `1e2` ) )
                                        act = zabaputil_cl_util_jsch_num=>canonical( zabaputil_cl_util_jsch_num=>normalize( `100.00` ) ) ).

  ENDMETHOD.

ENDCLASS.
