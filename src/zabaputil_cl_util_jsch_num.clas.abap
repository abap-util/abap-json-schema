"! <p class="shorttext synchronized">JSON Schema - exact numbers</p>
"! A JSON number as a normalised decimal: a sign, the digits without leading
"! and trailing zeros, and a power of ten - the value is digits x 10^exp.
"! Comparing, the integer check and multipleOf work on that form, exactly:
"! a JSON number has no limit of size or precision, and f and decfloat34
"! would round.
CLASS zabaputil_cl_util_jsch_num DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! A number: digits x 10^exp, negative when neg is set. Zero has no
      "! digits, exp 0 and no sign
      BEGIN OF ty_s_num,
        neg    TYPE abap_bool,
        digits TYPE string,
        exp    TYPE i,
      END OF ty_s_num.

    "! A JSON number (RFC 8259) in its normalised form.
    "! Raises zabaputil_cx_util_jsch_error for a text that is no JSON number
    "! and for an exponent beyond nine digits.
    "! @parameter val    | the number as written: -12.50e3
    "! @parameter result | the normalised number: neg, digits 125, exp 2
    CLASS-METHODS normalize
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_num.

    "! The order of two numbers. Never raises.
    "! @parameter a      | the first number
    "! @parameter b      | the second number
    "! @parameter result | -1 when a is less than b, 0 when they are equal, 1 when a is greater
    CLASS-METHODS compare
      IMPORTING
        a             TYPE ty_s_num
        b             TYPE ty_s_num
      RETURNING
        VALUE(result) TYPE i.

    "! Whether a number has no fraction - 1.0 and 1e2 have none. Never raises.
    "! @parameter val    | the number
    "! @parameter result | abap_true for an integer
    CLASS-METHODS is_integer
      IMPORTING
        val           TYPE ty_s_num
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Whether a number is an integer multiple of another - exactly, at any
    "! size. Never raises.
    "! @parameter val     | the number
    "! @parameter divisor | the number it should be a multiple of; zero gives abap_false
    "! @parameter result  | abap_true when val / divisor is an integer
    CLASS-METHODS is_multiple
      IMPORTING
        val           TYPE ty_s_num
        divisor       TYPE ty_s_num
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! One text per value: equal numbers give the same text (-125e-1 for
    "! -12.50). A key for comparing and hashing, not for display. Never raises.
    "! @parameter val    | the number
    "! @parameter result | sign, digits, e and the power of ten; 0 for zero
    CLASS-METHODS canonical
      IMPORTING
        val           TYPE ty_s_num
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

    CONSTANTS c_digits TYPE string VALUE `0123456789`.

    "! The order of two digit strings without leading zeros
    CLASS-METHODS compare_digits
      IMPORTING
        a             TYPE string
        b             TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! a - b of two digit strings, a not less than b; no leading zeros
    CLASS-METHODS subtract
      IMPORTING
        a             TYPE string
        b             TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Whether digits followed by zeros leave no remainder when divided by
    "! divisor
    CLASS-METHODS remainder_is_zero
      IMPORTING
        digits        TYPE string
        zeros         TYPE i
        divisor       TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS fail
      IMPORTING
        val TYPE clike.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_num IMPLEMENTATION.

  METHOD normalize.

    DATA lv_int TYPE string.
    DATA lv_frac TYPE string.
    DATA lv_exp_text TYPE string.
    DATA lv_exp_neg TYPE abap_bool.
    DATA lv_exp TYPE i.

    DATA temp3 TYPE string.
    DATA lv_val LIKE temp3.
    DATA lv_rest LIKE lv_val.
    DATA lv_e TYPE i.
        DATA temp1 TYPE xsdboolean.
    DATA lv_dot TYPE i.
    DATA lv_digits TYPE string.
    temp3 = val.
    lv_val = temp3.
    lv_rest = lv_val.

    IF lv_rest IS NOT INITIAL AND substring( val = lv_rest len = 1 ) = `-`.
      result-neg = abap_true.
      lv_rest = substring( val = lv_rest off = 1 ).
    ENDIF.

    " the exponent
    lv_e = find( val = to_lower( lv_rest ) sub = `e` ).
    IF lv_e >= 0.
      lv_exp_text = substring( val = lv_rest off = lv_e + 1 ).
      lv_rest = substring( val = lv_rest len = lv_e ).
      IF lv_exp_text IS NOT INITIAL AND ( substring( val = lv_exp_text len = 1 ) = `+`
                                       OR substring( val = lv_exp_text len = 1 ) = `-` ).
        temp1 = boolc( substring( val = lv_exp_text len = 1 ) = `-` ).
        lv_exp_neg = temp1.
        lv_exp_text = substring( val = lv_exp_text off = 1 ).
      ENDIF.
      IF lv_exp_text IS INITIAL OR lv_exp_text CN c_digits.
        fail( lv_val ).
      ENDIF.
      lv_exp_text = shift_left( val = lv_exp_text sub = `0` ).
      IF strlen( lv_exp_text ) > 9.
        RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
          EXPORTING
            val = |The exponent of the number { lv_val } is too large|.
      ENDIF.
      IF lv_exp_text IS NOT INITIAL.
        lv_exp = lv_exp_text.
      ENDIF.
      IF lv_exp_neg = abap_true.
        lv_exp = 0 - lv_exp.
      ENDIF.
    ENDIF.

    " the integer part and the fraction
    lv_dot = find( val = lv_rest sub = `.` ).
    IF lv_dot >= 0.
      lv_int = substring( val = lv_rest len = lv_dot ).
      lv_frac = substring( val = lv_rest off = lv_dot + 1 ).
      IF lv_frac IS INITIAL OR lv_frac CN c_digits.
        fail( lv_val ).
      ENDIF.
    ELSE.
      lv_int = lv_rest.
    ENDIF.
    IF lv_int IS INITIAL OR lv_int CN c_digits
        OR ( strlen( lv_int ) > 1 AND substring( val = lv_int len = 1 ) = `0` ).
      fail( lv_val ).
    ENDIF.

    result-digits = shift_left( val = lv_int && lv_frac sub = `0` ).
    result-exp = lv_exp - strlen( lv_frac ).
    IF result-digits IS INITIAL.
      CLEAR result.
      RETURN.
    ENDIF.
    lv_digits = shift_right( val = result-digits sub = `0` ).
    result-exp = result-exp + strlen( result-digits ) - strlen( lv_digits ).
    result-digits = lv_digits.

  ENDMETHOD.

  METHOD fail.

    RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
      EXPORTING
        val = |{ val } is no JSON number|.

  ENDMETHOD.

  METHOD compare.

    DATA lv_a TYPE string.
    DATA lv_b TYPE string.

    " the signs first - zero has none
    DATA temp4 TYPE i.
    DATA lv_sign_a LIKE temp4.
    DATA temp5 TYPE i.
    DATA lv_sign_b LIKE temp5.
      DATA temp6 TYPE i.
    DATA lv_top_a TYPE i.
    DATA lv_top_b TYPE i.
      DATA temp7 TYPE i.
      DATA temp8 TYPE i.
    IF a-digits IS INITIAL.
      temp4 = 0.
    ELSEIF a-neg = abap_true.
      temp4 = -1.
    ELSE.
      temp4 = 1.
    ENDIF.
    lv_sign_a = temp4.
    IF b-digits IS INITIAL.
      temp5 = 0.
    ELSEIF b-neg = abap_true.
      temp5 = -1.
    ELSE.
      temp5 = 1.
    ENDIF.
    lv_sign_b = temp5.
    IF lv_sign_a <> lv_sign_b.
      IF lv_sign_a < lv_sign_b.
        temp6 = -1.
      ELSE.
        temp6 = 1.
      ENDIF.
      result = temp6.
      RETURN.
    ENDIF.
    IF lv_sign_a = 0.
      RETURN.
    ENDIF.

    " the same sign: the place of the first digit, then the digits
    lv_top_a = strlen( a-digits ) + a-exp.
    lv_top_b = strlen( b-digits ) + b-exp.
    IF lv_top_a <> lv_top_b.
      IF lv_top_a < lv_top_b.
        temp7 = -1.
      ELSE.
        temp7 = 1.
      ENDIF.
      result = temp7.
    ELSE.
      lv_a = a-digits.
      lv_b = b-digits.
      WHILE strlen( lv_a ) < strlen( lv_b ).
        lv_a = lv_a && `0`.
      ENDWHILE.
      WHILE strlen( lv_b ) < strlen( lv_a ).
        lv_b = lv_b && `0`.
      ENDWHILE.
      IF lv_a < lv_b.
        temp8 = -1.
      ELSEIF lv_a > lv_b.
        temp8 = 1.
      ELSE.
        temp8 = 0.
      ENDIF.
      result = temp8.
    ENDIF.
    IF lv_sign_a < 0.
      result = 0 - result.
    ENDIF.

  ENDMETHOD.

  METHOD is_integer.

    DATA temp2 TYPE xsdboolean.
    temp2 = boolc( val-exp >= 0 ).
    result = temp2.

  ENDMETHOD.

  METHOD is_multiple.
    DATA lv_e TYPE zabaputil_cl_util_jsch_num=>ty_s_num-exp.

    IF divisor-digits IS INITIAL.
      RETURN.
    ENDIF.
    IF val-digits IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.

    " val / divisor = ( A / B ) x 10^e with A and B the digits. For e < 0
    " that is an integer only if A ended in zeros - normalised, it does not
    lv_e = val-exp - divisor-exp.
    IF lv_e < 0.
      RETURN.
    ENDIF.
    " zeros help only against the factors 2 and 5 of the divisor - a divisor
    " of n digits has fewer than 4n of each; more zeros change nothing, and
    " 1e999999999 has a billion of them
    IF lv_e > 4 * strlen( divisor-digits ).
      lv_e = 4 * strlen( divisor-digits ).
    ENDIF.
    result = remainder_is_zero( digits  = val-digits
                                zeros   = lv_e
                                divisor = divisor-digits ).

  ENDMETHOD.

  METHOD remainder_is_zero.

    DATA lv_rest TYPE p LENGTH 16 DECIMALS 0.
    DATA lv_divisor TYPE p LENGTH 16 DECIMALS 0.
    DATA lv_rest_text TYPE string.
    DATA lv_digit TYPE string.
    DATA lv_pos TYPE i.

    DATA lv_len TYPE i.
    DATA lv_all TYPE i.
        DATA temp9 TYPE string.
        DATA temp10 TYPE i.
      DATA temp3 TYPE xsdboolean.
      DATA temp11 TYPE string.
    DATA temp4 TYPE xsdboolean.
    lv_len = strlen( digits ).
    lv_all = lv_len + zeros.

    " a divisor of up to 29 digits: the remainder times ten fits a packed
    " number of 31 digits
    IF strlen( divisor ) <= 29.
      lv_divisor = divisor.
      WHILE lv_pos < lv_all.
        IF lv_pos < lv_len.
          temp9 = substring( val = digits off = lv_pos len = 1 ).
        ELSE.
          temp9 = `0`.
        ENDIF.
        lv_digit = temp9.
        temp10 = lv_digit.
        lv_rest = ( lv_rest * 10 + temp10 ) MOD lv_divisor.
        " a remainder of zero followed by zeros only stays zero
        IF lv_rest = 0 AND lv_pos >= lv_len.
          EXIT.
        ENDIF.
        lv_pos = lv_pos + 1.
      ENDWHILE.
      temp3 = boolc( lv_rest = 0 ).
      result = temp3.
      RETURN.
    ENDIF.

    " a longer divisor: long division on the digit strings
    WHILE lv_pos < lv_all.
      IF lv_pos < lv_len.
        temp11 = substring( val = digits off = lv_pos len = 1 ).
      ELSE.
        temp11 = `0`.
      ENDIF.
      lv_digit = temp11.
      lv_rest_text = shift_left( val = lv_rest_text && lv_digit sub = `0` ).
      WHILE compare_digits( a = lv_rest_text
                            b = divisor ) >= 0.
        lv_rest_text = subtract( a = lv_rest_text
                                 b = divisor ).
      ENDWHILE.
      IF lv_rest_text IS INITIAL AND lv_pos >= lv_len.
        EXIT.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.
    temp4 = boolc( lv_rest_text IS INITIAL ).
    result = temp4.

  ENDMETHOD.

  METHOD compare_digits.
      DATA temp12 TYPE i.
      DATA temp13 TYPE i.

    IF strlen( a ) <> strlen( b ).
      IF strlen( a ) < strlen( b ).
        temp12 = -1.
      ELSE.
        temp12 = 1.
      ENDIF.
      result = temp12.
    ELSE.
      IF a < b.
        temp13 = -1.
      ELSEIF a > b.
        temp13 = 1.
      ELSE.
        temp13 = 0.
      ENDIF.
      result = temp13.
    ENDIF.

  ENDMETHOD.

  METHOD subtract.

    DATA lv_borrow TYPE i.
    DATA lv_digit TYPE i.

    DATA lv_a TYPE i.
    DATA lv_b TYPE i.
      DATA temp14 TYPE i.
        DATA temp15 TYPE i.
    lv_a = strlen( a ) - 1.
    lv_b = strlen( b ) - 1.
    WHILE lv_a >= 0.
      temp14 = substring( val = a off = lv_a len = 1 ).
      lv_digit = temp14 - lv_borrow.
      IF lv_b >= 0.
        temp15 = substring( val = b off = lv_b len = 1 ).
        lv_digit = lv_digit - temp15.
      ENDIF.
      IF lv_digit < 0.
        lv_digit = lv_digit + 10.
        lv_borrow = 1.
      ELSE.
        lv_borrow = 0.
      ENDIF.
      result = substring( val = c_digits off = lv_digit len = 1 ) && result.
      lv_a = lv_a - 1.
      lv_b = lv_b - 1.
    ENDWHILE.
    result = shift_left( val = result sub = `0` ).

  ENDMETHOD.

  METHOD canonical.
    DATA temp16 TYPE string.

    IF val-digits IS INITIAL.
      result = `0`.
      RETURN.
    ENDIF.
    IF val-neg = abap_true.
      temp16 = `-`.
    ELSE.
      CLEAR temp16.
    ENDIF.
    result = temp16 && val-digits && |e{ val-exp }|.

  ENDMETHOD.

ENDCLASS.
