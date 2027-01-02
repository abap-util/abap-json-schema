"! <p class="shorttext synchronized">JSON Schema - regular expressions</p>
"! The patterns of JSON Schema (pattern, patternProperties) are ECMA-262
"! regular expressions; ABAP has PCRE and, below 7.55, POSIX. translate( )
"! writes a pattern so that the engine of the context class reads it the
"! way ECMA-262 means it: the classes \d \w \s and the dot as ECMA-262
"! defines them, $ as the end of the text, the escapes of ECMA-262 as the
"! characters they stand for. search( ) looks for the pattern anywhere in a
"! text. A pattern the engine cannot read raises - it is never matched in
"! another way.
CLASS zabaputil_cl_util_jsch_regex DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! An ECMA-262 pattern for the ABAP engine.
    "! Raises zabaputil_cx_util_jsch_error for an escape at the end of the
    "! pattern and for a bracket expression that is not closed.
    "! @parameter pattern | the pattern as JSON Schema has it: ^[a-z]+\d$
    "! @parameter result  | the same pattern for PCRE: ^[a-z]+[0-9]\z
    CLASS-METHODS translate
      IMPORTING
        pattern       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Whether a pattern is found anywhere in a text, as ECMA-262 searches.
    "! Raises zabaputil_cx_util_jsch_error when the engine cannot read the
    "! translated pattern - an invalid pattern, or a construct the engine of
    "! the release lacks (POSIX below 7.55: no lookbehind, no lazy
    "! quantifier).
    "! @parameter pattern | the pattern as JSON Schema has it
    "! @parameter text    | the text
    "! @parameter result  | abap_true when the pattern matches a part of the text
    CLASS-METHODS search
      IMPORTING
        pattern       TYPE clike
        !text         TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_cache,
        pattern     TYPE string,
        translation TYPE string,
      END OF ty_s_cache.
    TYPES ty_t_cache TYPE HASHED TABLE OF ty_s_cache WITH UNIQUE KEY pattern.

    CONSTANTS c_hex TYPE string VALUE `0123456789abcdef`.
    CONSTANTS c_syntax TYPE string VALUE `^$\.*+?()[]{}|/`.
    CONSTANTS c_word TYPE string VALUE `a-zA-Z0-9_`.
    "! The escapes that stand for a set of characters
    CONSTANTS c_sets TYPE string VALUE `dDwWsS`.

    CLASS-DATA gt_cache TYPE ty_t_cache.
    CLASS-DATA gv_space TYPE string.
    CLASS-DATA gv_line_end TYPE string.
    CLASS-DATA gv_extended TYPE string.

    "! The characters of \s and of the line ends, once - see AGENTS.md
    CLASS-METHODS init.

    "! A character as a literal of the pattern
    CLASS-METHODS literal
      IMPORTING
        val           TYPE string
        in_class      TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

    "! The value of hexadecimal digits; -1 when one is no hexadecimal digit
    CLASS-METHODS hex_value
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE i.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_regex IMPLEMENTATION.

  METHOD init.

    DATA lv_code TYPE i.

    IF gv_space IS NOT INITIAL.
      RETURN.
    ENDIF.

    " WhiteSpace and LineTerminator of ECMA-262: tab, line feed, vertical
    " tab, form feed, carriage return, space, no-break space, the space
    " separators of Unicode, line and paragraph separator, BOM - as literal
    " characters, which PCRE, POSIX and JavaScript read alike
    gv_space = `\t\n\x0B\f\r `.
    LOOP AT VALUE string_table( ( `160` ) ( `5760` ) ( `8232` ) ( `8233` ) ( `8239` ) ( `8287` )
                                ( `12288` ) ( `65279` ) ) INTO DATA(lv_text).
      gv_space = gv_space && zabaputil_cl_util_jsch_json=>char_by_code_point( CONV i( lv_text ) ).
    ENDLOOP.
    " U+2000 to U+200A
    lv_code = 8192.
    WHILE lv_code <= 8202.
      gv_space = gv_space && zabaputil_cl_util_jsch_json=>char_by_code_point( lv_code ).
      lv_code = lv_code + 1.
    ENDWHILE.

    gv_line_end = `\n\r` && zabaputil_cl_util_jsch_json=>char_by_code_point( 8232 )
                         && zabaputil_cl_util_jsch_json=>char_by_code_point( 8233 ).

    " what PCRE skips outside a bracket expression: CREATE_PCRE of ABAP turns
    " on the extended mode unless told otherwise - white space is ignored
    " there and # starts a comment
    gv_extended = ` #`.
    LOOP AT VALUE string_table( ( `9` ) ( `10` ) ( `11` ) ( `12` ) ( `13` ) ( `133` )
                                ( `8206` ) ( `8207` ) ( `8232` ) ( `8233` ) ) INTO lv_text.
      gv_extended = gv_extended && zabaputil_cl_util_jsch_json=>char_by_code_point( CONV i( lv_text ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD hex_value.

    DATA lv_pos TYPE i.

    IF val IS INITIAL.
      result = -1.
      RETURN.
    ENDIF.
    WHILE lv_pos < strlen( val ).
      DATA(lv_digit) = find( val = c_hex sub = to_lower( substring( val = val off = lv_pos len = 1 ) ) ).
      IF lv_digit < 0 OR result > 1114111.
        result = -1.
        RETURN.
      ENDIF.
      result = result * 16 + lv_digit.
      lv_pos = lv_pos + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD literal.

    IF in_class = abap_true.
      result = COND #( WHEN val = `\` OR val = `]` OR val = `[` OR val = `^` OR val = `-`
                       THEN `\` && val
                       ELSE val ).
    ELSE.
      result = COND #( WHEN c_syntax CS val AND val IS NOT INITIAL
                       THEN `\` && val
                       WHEN gv_extended CS val AND val IS NOT INITIAL
                       THEN `[` && val && `]`
                       ELSE val ).
    ENDIF.

  ENDMETHOD.

  METHOD translate.

    DATA lv_char TYPE string.
    DATA lv_next TYPE string.
    DATA lv_in_class TYPE abap_bool.
    DATA lv_end TYPE i.
    DATA lv_code TYPE i.
    DATA lv_set TYPE abap_bool.
    DATA lv_behind_set TYPE abap_bool.

    init( ).
    DATA(lv_pattern) = CONV string( pattern ).
    DATA(lv_len) = strlen( lv_pattern ).
    DATA(lv_pos) = 0.

    WHILE lv_pos < lv_len.
      lv_char = substring( val = lv_pattern off = lv_pos len = 1 ).
      lv_pos = lv_pos + 1.
      lv_behind_set = lv_set.
      lv_set = abap_false.

      IF lv_char = `\`.
        IF lv_pos >= lv_len.
          RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
            EXPORTING
              val = |The pattern { lv_pattern } ends with a backslash|.
        ENDIF.
        lv_next = substring( val = lv_pattern off = lv_pos len = 1 ).
        lv_pos = lv_pos + 1.
        lv_set = xsdbool( lv_next CA c_sets ).
        CASE lv_next.
          WHEN `d`.
            result = result && COND #( WHEN lv_in_class = abap_true THEN `0-9` ELSE `[0-9]` ).
          WHEN `w`.
            result = result && COND #( WHEN lv_in_class = abap_true THEN c_word ELSE `[` && c_word && `]` ).
          WHEN `s`.
            result = result && COND #( WHEN lv_in_class = abap_true THEN gv_space ELSE `[` && gv_space && `]` ).
          WHEN `D`.
            " inside a bracket expression the complement has no explicit form;
            " \D and \W mean the same in PCRE there
            result = result && COND #( WHEN lv_in_class = abap_true THEN `\D` ELSE `[^0-9]` ).
          WHEN `W`.
            result = result && COND #( WHEN lv_in_class = abap_true THEN `\W` ELSE `[^` && c_word && `]` ).
          WHEN `S`.
            result = result && COND #( WHEN lv_in_class = abap_true THEN `\S` ELSE `[^` && gv_space && `]` ).
          WHEN `b`.
            " in a bracket expression the backspace, else the word boundary
            result = result && COND #( WHEN lv_in_class = abap_true THEN `\x08` ELSE `\b` ).
          WHEN `B`.
            result = result && `\B`.
          WHEN `t` OR `n` OR `r` OR `f`.
            result = result && `\` && lv_next.
          WHEN `v`.
            " \v of PCRE is every vertical space - ECMA-262 means the one character
            result = result && `\x0B`.
          WHEN `0`.
            result = result && `\x00`.
          WHEN `c`.
            " \cX: the control character of a letter
            IF lv_pos < lv_len AND to_upper( substring( val = lv_pattern off = lv_pos len = 1 ) ) CA `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.
              lv_code = find( val = `ABCDEFGHIJKLMNOPQRSTUVWXYZ` sub = to_upper( substring( val = lv_pattern off = lv_pos len = 1 ) ) ) + 1.
              result = result && `\x` && substring( val = c_hex off = lv_code DIV 16 len = 1 )
                                       && substring( val = c_hex off = lv_code MOD 16 len = 1 ).
              lv_pos = lv_pos + 1.
            ELSE.
              result = result && literal( val      = `\`
                                          in_class = lv_in_class ) && `c`.
            ENDIF.
          WHEN `x`.
            lv_code = COND #( WHEN lv_pos + 2 <= lv_len THEN hex_value( substring( val = lv_pattern off = lv_pos len = 2 ) ) ELSE -1 ).
            IF lv_code >= 0.
              result = result && `\x` && to_lower( substring( val = lv_pattern off = lv_pos len = 2 ) ).
              lv_pos = lv_pos + 2.
            ELSE.
              result = result && `x`.
            ENDIF.
          WHEN `u`.
            " \u{...} and \uXXXX: the character itself
            lv_code = -1.
            IF lv_pos < lv_len AND substring( val = lv_pattern off = lv_pos len = 1 ) = `{`.
              lv_end = find( val = lv_pattern sub = `}` off = lv_pos ).
              IF lv_end > lv_pos + 1.
                lv_code = hex_value( substring( val = lv_pattern off = lv_pos + 1 len = lv_end - lv_pos - 1 ) ).
                IF lv_code >= 0 AND lv_code <= 1114111.
                  lv_pos = lv_end + 1.
                ELSE.
                  lv_code = -1.
                ENDIF.
              ENDIF.
            ELSEIF lv_pos + 4 <= lv_len.
              lv_code = hex_value( substring( val = lv_pattern off = lv_pos len = 4 ) ).
              IF lv_code >= 0.
                lv_pos = lv_pos + 4.
              ENDIF.
            ENDIF.
            IF lv_code >= 0.
              result = result && literal( val      = zabaputil_cl_util_jsch_json=>char_by_code_point( lv_code )
                                          in_class = lv_in_class ).
            ELSE.
              result = result && `u`.
            ENDIF.
          WHEN `p` OR `P` OR `k`.
            " Unicode properties and named back references read the same in PCRE
            result = result && `\` && lv_next.
          WHEN OTHERS.
            IF lv_next CA `123456789`.
              " a back reference
              result = result && `\` && lv_next.
            ELSEIF lv_next CA `abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ`.
              " an identity escape: the letter itself - in PCRE \a, \e, \A, \z,
              " \Q and the others have a meaning of their own
              result = result && lv_next.
            ELSE.
              result = result && literal( val      = lv_next
                                          in_class = lv_in_class ).
            ENDIF.
        ENDCASE.
        CONTINUE.
      ENDIF.

      IF lv_in_class = abap_true.
        CASE lv_char.
          WHEN `]`.
            lv_in_class = abap_false.
            result = result && `]`.
          WHEN `[`.
            " literal in ECMA-262; in PCRE [: would start a POSIX class
            result = result && `\[`.
          WHEN `-`.
            " next to \d, \w or \s no range but the hyphen itself - the
            " class written out would make one: [\w-.] the range _ to .
            IF ( lv_behind_set = abap_true AND substring( val = lv_pattern && `]` off = lv_pos len = 1 ) <> `]` )
                OR ( lv_pos + 1 < lv_len AND substring( val = lv_pattern off = lv_pos len = 1 ) = `\`
                     AND substring( val = lv_pattern off = lv_pos + 1 len = 1 ) CA c_sets ).
              result = result && `\-`.
            ELSE.
              result = result && `-`.
            ENDIF.
          WHEN OTHERS.
            result = result && lv_char.
        ENDCASE.
        CONTINUE.
      ENDIF.

      CASE lv_char.
        WHEN `[`.
          " [] matches nothing and [^] every character in ECMA-262; in PCRE
          " a ] right behind the [ would be a literal
          IF lv_pos < lv_len AND substring( val = lv_pattern off = lv_pos len = 1 ) = `]`.
            result = result && `(?!)`.
            lv_pos = lv_pos + 1.
          ELSEIF lv_pos + 1 < lv_len AND substring( val = lv_pattern off = lv_pos len = 2 ) = `^]`.
            result = result && `[\s\S]`.
            lv_pos = lv_pos + 2.
          ELSE.
            lv_in_class = abap_true.
            result = result && `[`.
            IF lv_pos < lv_len AND substring( val = lv_pattern off = lv_pos len = 1 ) = `^`.
              result = result && `^`.
              lv_pos = lv_pos + 1.
            ENDIF.
          ENDIF.
        WHEN `.`.
          result = result && `[^` && gv_line_end && `]`.
        WHEN `$`.
          " the end of the text - PCRE's $ also matches before a last line feed
          result = result && `\z`.
        WHEN OTHERS.
          result = result && COND #( WHEN gv_extended CS lv_char THEN `[` && lv_char && `]` ELSE lv_char ).
      ENDCASE.
    ENDWHILE.

    IF lv_in_class = abap_true.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The pattern { lv_pattern } has a bracket expression that is not closed|.
    ENDIF.

  ENDMETHOD.

  METHOD search.

    DATA(lv_pattern) = CONV string( pattern ).
    ASSIGN gt_cache[ pattern = lv_pattern ] TO FIELD-SYMBOL(<ls_cache>).
    IF sy-subrc <> 0.
      INSERT VALUE #( pattern     = lv_pattern
                      translation = translate( lv_pattern ) ) INTO TABLE gt_cache ASSIGNING <ls_cache>.
    ENDIF.

    " the context class matches the whole text: anything before and after
    " the pattern - greedy, POSIX has no lazy quantifier
    result = zabaputil_cl_util_jsch_context=>regex_match( val   = text
                                                          regex = `[\s\S]*(?:` && <ls_cache>-translation && `)[\s\S]*` ).

  ENDMETHOD.

ENDCLASS.
