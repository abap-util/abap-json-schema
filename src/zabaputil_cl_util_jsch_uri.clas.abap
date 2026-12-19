"! <p class="shorttext synchronized">JSON Schema - URIs</p>
"! URI references as JSON Schema uses them for $id and $ref: resolved
"! against a base URI after RFC 3986, section 5, and split into the URI of
"! a resource and the fragment inside it. Nothing is fetched.
CLASS zabaputil_cl_util_jsch_uri DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! The parts of a URI reference (RFC 3986, section 3)
      BEGIN OF ty_s_parts,
        scheme        TYPE string,
        has_authority TYPE abap_bool,
        authority     TYPE string,
        path          TYPE string,
        has_query     TYPE abap_bool,
        query         TYPE string,
        has_fragment  TYPE abap_bool,
        fragment      TYPE string,
      END OF ty_s_parts.

    "! A reference resolved against a base URI (RFC 3986, section 5.2).
    "! Never raises.
    "! @parameter base      | the base URI; may be empty or itself relative
    "! @parameter reference | the reference: an absolute URI, a path, a fragment alone
    "! @parameter result    | the target URI
    CLASS-METHODS resolve
      IMPORTING
        base          TYPE clike
        reference     TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The URI without its fragment. Never raises.
    "! @parameter uri    | the URI: https://example.com/a.json#/$defs/b
    "! @parameter result | https://example.com/a.json
    CLASS-METHODS without_fragment
      IMPORTING
        uri           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The fragment of a URI, percent-decoded.
    "! Raises zabaputil_cx_util_jsch_error as percent_decode( ) does.
    "! @parameter uri    | the URI: https://example.com/a.json#/$defs/b%20c
    "! @parameter result | /$defs/b c; empty when there is none
    CLASS-METHODS fragment
      IMPORTING
        uri           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The parts of a URI reference. Never raises.
    "! @parameter uri    | the URI reference
    "! @parameter result | its parts
    CLASS-METHODS parse
      IMPORTING
        uri           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_parts.

    "! A text with every %XX replaced by the character of its UTF-8 bytes.
    "! A % that is not followed by two hexadecimal digits stays.
    "! Raises zabaputil_cx_util_jsch_error for a run of %XX whose bytes are
    "! no UTF-8: a%FFb.
    "! @parameter val    | the text: a%20b
    "! @parameter result | a b
    CLASS-METHODS percent_decode
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

    CLASS-METHODS compose
      IMPORTING
        parts         TYPE ty_s_parts
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS remove_dot_segments
      IMPORTING
        path          TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_uri IMPLEMENTATION.

  METHOD parse.

    DATA temp1 TYPE string.
    DATA lv_rest LIKE temp1.
    DATA lv_pos TYPE i.
      DATA lv_scheme TYPE string.
    temp1 = uri.
    lv_rest = temp1.

    lv_pos = find( val = lv_rest sub = `#` ).
    IF lv_pos >= 0.
      result-has_fragment = abap_true.
      result-fragment = substring( val = lv_rest off = lv_pos + 1 ).
      lv_rest = substring( val = lv_rest len = lv_pos ).
    ENDIF.

    lv_pos = find( val = lv_rest sub = `?` ).
    IF lv_pos >= 0.
      result-has_query = abap_true.
      result-query = substring( val = lv_rest off = lv_pos + 1 ).
      lv_rest = substring( val = lv_rest len = lv_pos ).
    ENDIF.

    " a scheme: a letter, then letters, digits, + - . up to the first colon,
    " which comes before any slash
    lv_pos = find( val = lv_rest sub = `:` ).
    IF lv_pos > 0.
      lv_scheme = substring( val = lv_rest len = lv_pos ).
      IF lv_scheme NA `/`
          AND to_lower( substring( val = lv_scheme len = 1 ) ) CA `abcdefghijklmnopqrstuvwxyz`
          AND to_lower( lv_scheme ) CO `abcdefghijklmnopqrstuvwxyz0123456789+-.`.
        result-scheme = lv_scheme.
        lv_rest = substring( val = lv_rest off = lv_pos + 1 ).
      ENDIF.
    ENDIF.

    IF strlen( lv_rest ) >= 2 AND substring( val = lv_rest len = 2 ) = `//`.
      result-has_authority = abap_true.
      lv_rest = substring( val = lv_rest off = 2 ).
      lv_pos = find( val = lv_rest sub = `/` ).
      IF lv_pos >= 0.
        result-authority = substring( val = lv_rest len = lv_pos ).
        lv_rest = substring( val = lv_rest off = lv_pos ).
      ELSE.
        result-authority = lv_rest.
        CLEAR lv_rest.
      ENDIF.
    ENDIF.

    result-path = lv_rest.

  ENDMETHOD.

  METHOD compose.

    IF parts-scheme IS NOT INITIAL.
      result = parts-scheme && `:`.
    ENDIF.
    IF parts-has_authority = abap_true.
      result = result && `//` && parts-authority.
    ENDIF.
    result = result && parts-path.
    IF parts-has_query = abap_true.
      result = result && `?` && parts-query.
    ENDIF.
    IF parts-has_fragment = abap_true.
      result = result && `#` && parts-fragment.
    ENDIF.

  ENDMETHOD.

  METHOD remove_dot_segments.

    " RFC 3986, section 5.2.4
    DATA lv_in LIKE path.
        DATA temp2 TYPE string.
        DATA lv_last TYPE i.
        DATA temp3 TYPE string.
        DATA lv_next TYPE i.
    lv_in = path.
    WHILE lv_in IS NOT INITIAL.
      IF strlen( lv_in ) >= 3 AND substring( val = lv_in len = 3 ) = `../`.
        lv_in = substring( val = lv_in off = 3 ).
      ELSEIF strlen( lv_in ) >= 2 AND substring( val = lv_in len = 2 ) = `./`.
        lv_in = substring( val = lv_in off = 2 ).
      ELSEIF strlen( lv_in ) >= 3 AND substring( val = lv_in len = 3 ) = `/./`.
        lv_in = substring( val = lv_in off = 2 ).
      ELSEIF lv_in = `/.`.
        lv_in = `/`.
      ELSEIF ( strlen( lv_in ) >= 4 AND substring( val = lv_in len = 4 ) = `/../` ) OR lv_in = `/..`.
        IF lv_in = `/..`.
          temp2 = `/`.
        ELSE.
          temp2 = substring( val = lv_in off = 3 ).
        ENDIF.
        lv_in = temp2.
        lv_last = find( val = result sub = `/` occ = -1 ).
        IF lv_last >= 0.
          temp3 = substring( val = result len = lv_last ).
        ELSE.
          temp3 = ``.
        ENDIF.
        result = temp3.
      ELSEIF lv_in = `.` OR lv_in = `..`.
        CLEAR lv_in.
      ELSE.
        " the first segment, with its leading slash, up to the next slash
        lv_next = find( val = lv_in sub = `/` off = 1 ).
        IF substring( val = lv_in len = 1 ) <> `/`.
          lv_next = find( val = lv_in sub = `/` ).
        ENDIF.
        IF lv_next < 0.
          result = result && lv_in.
          CLEAR lv_in.
        ELSE.
          result = result && substring( val = lv_in len = lv_next ).
          lv_in = substring( val = lv_in off = lv_next ).
        ENDIF.
      ENDIF.
    ENDWHILE.

  ENDMETHOD.

  METHOD resolve.

    DATA ls_target TYPE ty_s_parts.

    DATA ls_ref TYPE zabaputil_cl_util_jsch_uri=>ty_s_parts.
    DATA ls_base TYPE zabaputil_cl_util_jsch_uri=>ty_s_parts.
              DATA lv_last TYPE i.
              DATA temp4 TYPE zabaputil_cl_util_jsch_uri=>ty_s_parts-path.
    ls_ref = parse( reference ).
    ls_base = parse( base ).

    " RFC 3986, section 5.2.2
    IF ls_ref-scheme IS NOT INITIAL.
      ls_target = ls_ref.
      ls_target-path = remove_dot_segments( ls_ref-path ).
    ELSE.
      IF ls_ref-has_authority = abap_true.
        ls_target = ls_ref.
        ls_target-path = remove_dot_segments( ls_ref-path ).
      ELSE.
        IF ls_ref-path IS INITIAL.
          ls_target-path = ls_base-path.
          ls_target-has_query = ls_ref-has_query.
          ls_target-query = ls_ref-query.
          IF ls_ref-has_query = abap_false.
            ls_target-has_query = ls_base-has_query.
            ls_target-query = ls_base-query.
          ENDIF.
        ELSE.
          IF substring( val = ls_ref-path len = 1 ) = `/`.
            ls_target-path = remove_dot_segments( ls_ref-path ).
          ELSE.
            " RFC 3986, section 5.2.3: merge
            IF ls_base-has_authority = abap_true AND ls_base-path IS INITIAL.
              ls_target-path = `/` && ls_ref-path.
            ELSE.
              lv_last = find( val = ls_base-path sub = `/` occ = -1 ).
              IF lv_last >= 0.
                temp4 = substring( val = ls_base-path len = lv_last + 1 ).
              ELSE.
                CLEAR temp4.
              ENDIF.
              ls_target-path = temp4
                            && ls_ref-path.
            ENDIF.
            ls_target-path = remove_dot_segments( ls_target-path ).
          ENDIF.
          ls_target-has_query = ls_ref-has_query.
          ls_target-query = ls_ref-query.
        ENDIF.
        ls_target-has_authority = ls_base-has_authority.
        ls_target-authority = ls_base-authority.
      ENDIF.
      ls_target-scheme = ls_base-scheme.
    ENDIF.
    ls_target-has_fragment = ls_ref-has_fragment.
    ls_target-fragment = ls_ref-fragment.

    result = compose( ls_target ).

  ENDMETHOD.

  METHOD without_fragment.
    DATA lv_pos TYPE i.

    result = uri.
    lv_pos = find( val = result sub = `#` ).
    IF lv_pos >= 0.
      result = substring( val = result len = lv_pos ).
    ENDIF.

  ENDMETHOD.

  METHOD fragment.

    DATA temp5 TYPE string.
    DATA lv_uri LIKE temp5.
    DATA lv_pos TYPE i.
    temp5 = uri.
    lv_uri = temp5.
    lv_pos = find( val = lv_uri sub = `#` ).
    IF lv_pos >= 0.
      result = percent_decode( substring( val = lv_uri off = lv_pos + 1 ) ).
    ENDIF.

  ENDMETHOD.

  METHOD percent_decode.

    DATA lv_hex TYPE string.
    DATA lv_from TYPE i.

    DATA temp6 TYPE string.
    DATA lv_val LIKE temp6.
    DATA lv_len TYPE i.
    DATA lv_pos TYPE i.
    temp6 = val.
    lv_val = temp6.
    IF lv_val NS `%`.
      result = lv_val.
      RETURN.
    ENDIF.

    " a run of %XX is one sequence of UTF-8 bytes
    lv_len = strlen( lv_val ).
    lv_pos = 0.
    WHILE lv_pos < lv_len.
      IF substring( val = lv_val off = lv_pos len = 1 ) = `%` AND lv_pos + 3 <= lv_len
          AND to_upper( substring( val = lv_val off = lv_pos + 1 len = 2 ) ) CO `0123456789ABCDEF`.
        result = result && substring( val = lv_val off = lv_from len = lv_pos - lv_from ).
        CLEAR lv_hex.
        WHILE lv_pos + 3 <= lv_len AND substring( val = lv_val off = lv_pos len = 1 ) = `%`
            AND to_upper( substring( val = lv_val off = lv_pos + 1 len = 2 ) ) CO `0123456789ABCDEF`.
          lv_hex = lv_hex && to_upper( substring( val = lv_val off = lv_pos + 1 len = 2 ) ).
          lv_pos = lv_pos + 3.
        ENDWHILE.
        result = result && zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                               zabaputil_cl_util_jsch_context=>conv_get_xstring_by_hex( lv_hex ) ).
        lv_from = lv_pos.
      ELSE.
        lv_pos = lv_pos + 1.
      ENDIF.
    ENDWHILE.
    result = result && substring( val = lv_val off = lv_from len = lv_len - lv_from ).

  ENDMETHOD.

ENDCLASS.
