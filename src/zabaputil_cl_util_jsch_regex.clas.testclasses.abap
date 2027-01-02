CLASS ltcl_regex DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS translate_classes FOR TESTING.
    METHODS translate_escapes FOR TESTING.
    METHODS translate_brackets FOR TESTING.
    METHODS translate_invalid FOR TESTING.
    METHODS search_anywhere FOR TESTING.
    METHODS search_anchors FOR TESTING.
    METHODS search_classes FOR TESTING.
    METHODS search_space_and_hash FOR TESTING.
    METHODS search_hyphen_next_to_class FOR TESTING.
    METHODS search_invalid FOR TESTING.

    METHODS found
      IMPORTING
        pattern       TYPE string
        !text         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS ltcl_regex IMPLEMENTATION.

  METHOD found.

    result = zabaputil_cl_util_jsch_regex=>search( pattern = pattern
                                                   text    = text ).

  ENDMETHOD.

  METHOD translate_classes.

    cl_abap_unit_assert=>assert_equals( exp = `^[a-z]+[0-9]\z`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `^[a-z]+\d$` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[a-zA-Z0-9_][^a-zA-Z0-9_][^0-9]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `\w\W\D` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[0-9a-zA-Z0-9_-]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[\d\w-]` ) ).
    " \s holds more than tab, line ends and blank: the no-break space as well
    cl_abap_unit_assert=>assert_char_cp( exp = `[\t\n\x0B\f\r *]`
                                         act = zabaputil_cl_util_jsch_regex=>translate( `\s` ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = |*{ zabaputil_cl_util_jsch_json=>char_by_code_point( 160 ) }*|
                                         act = zabaputil_cl_util_jsch_regex=>translate( `\s` ) ).
    " the dot: every character but the four line ends
    cl_abap_unit_assert=>assert_char_cp( exp = `a[^\n\r*]b`
                                         act = zabaputil_cl_util_jsch_regex=>translate( `a.b` ) ).

  ENDMETHOD.

  METHOD translate_escapes.

    cl_abap_unit_assert=>assert_equals( exp = `\/a\.b`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `\/a\.b` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A\x0B-\x41`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `\u0041\v-\x41` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `\$\x01`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `\u{24}\cA` ) ).
    " identity escapes of letters are the letters - not PCRE's \a, \e or \Q
    cl_abap_unit_assert=>assert_equals( exp = `aeQ`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `\a\e\Q` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `(a)\1\b\B\p{L}`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `(a)\1\b\B\p{L}` ) ).

  ENDMETHOD.

  METHOD translate_brackets.

    cl_abap_unit_assert=>assert_equals( exp = `(?!)`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[]` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[\s\S]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[^]` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[\[a]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[[a]` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[\x08.$]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[\b.$]` ) ).

  ENDMETHOD.

  METHOD translate_invalid.

    TRY.
        zabaputil_cl_util_jsch_regex=>translate( `abc\` ).
        cl_abap_unit_assert=>fail( `a backslash at the end was translated` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.
    TRY.
        zabaputil_cl_util_jsch_regex=>translate( `[a-z` ).
        cl_abap_unit_assert=>fail( `an open bracket expression was translated` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD search_anywhere.

    cl_abap_unit_assert=>assert_true( found( pattern = `a+`
                                             text    = `xxaaxx` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `a+`
                                              text    = `xxbbxx` ) ).
    " a pattern that matches the empty text is found in every text
    cl_abap_unit_assert=>assert_true( found( pattern = `a*`
                                             text    = `bbb` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `x?`
                                             text    = `` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `(ab)\1`
                                             text    = `xabab` ) ).

  ENDMETHOD.

  METHOD search_anchors.

    cl_abap_unit_assert=>assert_true( found( pattern = `^abc$`
                                             text    = `abc` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^abc$`
                                              text    = `xabc` ) ).
    " $ is the end of the text: not before a last line feed
    cl_abap_unit_assert=>assert_false( found( pattern = `^abc$`
                                              text    = `abc` && zabaputil_cl_util_jsch_context=>cv_char_util_newline ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^[a-z]{2,3}$`
                                             text    = `ab` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^[a-z]{2,3}$`
                                              text    = `abcd` ) ).

  ENDMETHOD.

  METHOD search_classes.
    DATA temp1 TYPE string.

    cl_abap_unit_assert=>assert_true( found( pattern = `^\d+$`
                                             text    = `0123` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^\d+$`
                                              text    = `12a` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^\s$`
                                             text    = zabaputil_cl_util_jsch_json=>char_by_code_point( 160 ) ) ).
    temp1 = zabaputil_cl_util_jsch_context=>cv_char_util_newline.
    cl_abap_unit_assert=>assert_false( found( pattern = `^.$`
                                              text    = temp1 ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^\w+@\w+\.com$`
                                             text    = `info@example.com` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^DE[0-9]{9}$`
                                             text    = `DE123456789` ) ).

  ENDMETHOD.

  METHOD search_space_and_hash.

    " PCRE in its extended mode skips a blank and reads # as a comment
    cl_abap_unit_assert=>assert_equals( exp = `^[A-Z]{2}[ ][0-9]{4}\z`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `^[A-Z]{2} [0-9]{4}$` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[#][ ][#][ #]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `#\u0020\#[ #]` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^[A-Z]{2} [0-9]{4}$`
                                             text    = `DE 1234` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^[A-Z]{2} [0-9]{4}$`
                                              text    = `DE1234` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^(#[0-9]+)$`
                                             text    = `#12` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^#[0-9]+$`
                                              text    = `abc` ) ).

  ENDMETHOD.

  METHOD search_hyphen_next_to_class.

    cl_abap_unit_assert=>assert_equals( exp = `[a-zA-Z0-9_\-.]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[\w-\.]` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[+\-0-9][a-c]`
                                        act = zabaputil_cl_util_jsch_regex=>translate( `[+-\d][a-c]` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$`
                                             text    = `first.last@example.com` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^[\w-~]+$`
                                             text    = `a-b` ) ).
    cl_abap_unit_assert=>assert_false( found( pattern = `^[\w-~]+$`
                                              text    = `a{b` ) ).
    cl_abap_unit_assert=>assert_true( found( pattern = `^[+-\d]+$`
                                             text    = `+49-30` ) ).
    " a range before and a hyphen at the end stay what they are
    cl_abap_unit_assert=>assert_true( found( pattern = `^[a-c\d-]+$`
                                             text    = `b-7` ) ).

  ENDMETHOD.

  METHOD search_invalid.

    TRY.
        found( pattern = `(a`
               text    = `a` ).
        cl_abap_unit_assert=>fail( `an invalid pattern was searched` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
