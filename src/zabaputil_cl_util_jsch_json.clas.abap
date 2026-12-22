"! <p class="shorttext synchronized">JSON Schema - JSON reader</p>
"! A JSON text (RFC 8259) as a tree of nodes. Every value of the text is one
"! node: its JSON kind, its parent, its member name or array index, and its
"! value as text - a string unescaped, a number exactly as written, true or
"! false. Node 1 is the root. The reader works on the string alone: no sXML,
"! no system call, the same on every release and under the transpiler.
CLASS zabaputil_cl_util_jsch_json DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    "! The JSON kinds - the names JSON Schema gives them in the keyword type
    CONSTANTS:
      BEGIN OF c_kind,
        object  TYPE string VALUE `object`,
        array   TYPE string VALUE `array`,
        string  TYPE string VALUE `string`,
        number  TYPE string VALUE `number`,
        boolean TYPE string VALUE `boolean`,
        null    TYPE string VALUE `null`,
      END OF c_kind.

    TYPES ty_t_id TYPE STANDARD TABLE OF i WITH DEFAULT KEY.

    TYPES:
      "! One value of the text
      BEGIN OF ty_s_node,
        "! The number of the node; 1 is the root
        id          TYPE i,
        "! The node of the object or array the value is in; 0 for the root
        parent      TYPE i,
        "! One of c_kind
        kind        TYPE string,
        "! The member name, when the parent is an object
        member_name TYPE string,
        "! The position in the parent, from 0 - array index or member order
        position    TYPE i,
        "! A string unescaped, a number as written, true or false; empty else
        value       TYPE string,
        "! The members or items, in their order
        t_child     TYPE ty_t_id,
      END OF ty_s_node.
    TYPES ty_t_node TYPE STANDARD TABLE OF ty_s_node WITH DEFAULT KEY.

    TYPES:
      "! The members of all objects, by object and name
      BEGIN OF ty_s_member,
        parent      TYPE i,
        member_name TYPE string,
        id          TYPE i,
      END OF ty_s_member.
    TYPES ty_t_member TYPE HASHED TABLE OF ty_s_member WITH UNIQUE KEY parent member_name.

    "! The nodes; the row number is the id
    DATA mt_node TYPE ty_t_node READ-ONLY.

    "! Reads a JSON text.
    "! Raises zabaputil_cx_util_jsch_error for a text that is not JSON - with
    "! the offset of the first character that is wrong - and for a member
    "! name that occurs twice in one object.
    "! @parameter json   | the JSON text
    "! @parameter result | the document
    CLASS-METHODS parse
      IMPORTING
        json          TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_jsch_json.

    "! The character of a Unicode code point. A surrogate (U+D800 to U+DFFF)
    "! and a number out of range give U+FFFD. Never raises.
    "! @parameter val    | the code point
    "! @parameter result | the character - two UTF-16 units above U+FFFF
    CLASS-METHODS char_by_code_point
      IMPORTING
        val           TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! A text as a JSON string, with the quotes. Never raises.
    "! @parameter val    | the text
    "! @parameter result | the JSON string
    CLASS-METHODS escape
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The kind of a node. Never raises.
    "! @parameter id     | the node
    "! @parameter result | one of c_kind; empty for an id that is not there
    METHODS kind
      IMPORTING
        id            TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The value of a node as text. Never raises.
    "! @parameter id     | the node
    "! @parameter result | a string unescaped, a number as written, true or false; empty else
    METHODS value
      IMPORTING
        id            TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The members of an object or the items of an array. Never raises.
    "! @parameter id     | the node
    "! @parameter result | the ids, in their order; empty for a scalar
    METHODS children
      IMPORTING
        id            TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_id.

    "! A member of an object by its name. Never raises.
    "! @parameter id          | the object
    "! @parameter member_name | the name
    "! @parameter result      | the node of the member; 0 when there is none
    METHODS member
      IMPORTING
        id            TYPE i
        member_name   TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! The JSON Pointer of a node (RFC 6901). Never raises.
    "! @parameter id     | the node
    "! @parameter result | empty for the root, else /name/0/...
    METHODS pointer
      IMPORTING
        id            TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The node a JSON Pointer names (RFC 6901), from a node on. Never raises.
    "! @parameter pointer | the pointer, empty or starting with /; ~0 and ~1 escaped
    "! @parameter from    | the node the pointer starts at
    "! @parameter result  | the node; 0 when the pointer names none
    METHODS resolve
      IMPORTING
        pointer       TYPE clike
        !from         TYPE i DEFAULT 1
      RETURNING
        VALUE(result) TYPE i.

    "! A node as compact JSON - the members in their order. Never raises.
    "! @parameter id     | the node
    "! @parameter result | the JSON text
    METHODS serialize
      IMPORTING
        id            TYPE i DEFAULT 1
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

    CONSTANTS c_hex TYPE string VALUE `0123456789ABCDEF`.
    CONSTANTS c_digits TYPE string VALUE `0123456789`.

    CLASS-DATA gv_space TYPE string.
    CLASS-DATA gv_control TYPE string.
    CLASS-DATA gv_tab TYPE string.
    CLASS-DATA gv_lf TYPE string.
    CLASS-DATA gv_cr TYPE string.
    CLASS-DATA gv_bs TYPE string.
    CLASS-DATA gv_ff TYPE string.

    DATA mv_json TYPE string.
    DATA mv_pos TYPE i.
    DATA mv_len TYPE i.
    DATA mt_member TYPE ty_t_member.

    "! The characters the reader needs, once - not in a class_constructor:
    "! the transpiler runs that when the class is loaded, before the
    "! context class is
    CLASS-METHODS init.

    CLASS-METHODS hex_byte
      IMPORTING
        val           TYPE i
      RETURNING
        VALUE(result) TYPE string.

    METHODS fail
      IMPORTING
        val TYPE clike.

    METHODS skip_space.

    METHODS add_node
      IMPORTING
        parent        TYPE i
        kind          TYPE string
        member_name   TYPE string OPTIONAL
        position      TYPE i
      RETURNING
        VALUE(result) TYPE i.

    METHODS read_value
      IMPORTING
        parent        TYPE i
        member_name   TYPE string OPTIONAL
        position      TYPE i
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE i.

    METHODS read_object
      IMPORTING
        id    TYPE i
        depth TYPE i.

    METHODS read_array
      IMPORTING
        id    TYPE i
        depth TYPE i.

    METHODS read_string
      RETURNING
        VALUE(result) TYPE string.

    METHODS read_hex4
      RETURNING
        VALUE(result) TYPE i.

    METHODS read_number
      RETURNING
        VALUE(result) TYPE string.

    METHODS read_digits
      RETURNING
        VALUE(result) TYPE i.

    METHODS read_literal
      IMPORTING
        val TYPE string.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_json IMPLEMENTATION.

  METHOD init.

    DATA lv_hex TYPE string.

    IF gv_control IS NOT INITIAL.
      RETURN.
    ENDIF.

    " the control characters U+0000 to U+001F, which a JSON string carries
    " only escaped - built from their UTF-8 bytes, which are the same
    DO 32 TIMES.
      lv_hex = lv_hex && hex_byte( sy-index - 1 ).
    ENDDO.
    gv_control = zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                     zabaputil_cl_util_jsch_context=>conv_get_xstring_by_hex( lv_hex ) ).
    gv_bs = substring( val = gv_control off = 8 len = 1 ).
    gv_tab = substring( val = gv_control off = 9 len = 1 ).
    gv_lf = substring( val = gv_control off = 10 len = 1 ).
    gv_ff = substring( val = gv_control off = 12 len = 1 ).
    gv_cr = substring( val = gv_control off = 13 len = 1 ).
    gv_space = ` ` && gv_tab && gv_lf && gv_cr.

  ENDMETHOD.

  METHOD hex_byte.

    result = substring( val = c_hex off = val DIV 16 len = 1 )
          && substring( val = c_hex off = val MOD 16 len = 1 ).

  ENDMETHOD.

  METHOD char_by_code_point.

    DATA lv_hex TYPE string.

    IF val < 0 OR val > 1114111 OR ( val >= 55296 AND val <= 57343 ).
      result = char_by_code_point( 65533 ).
      RETURN.
    ENDIF.

    " the UTF-8 bytes of the code point
    IF val < 128.
      lv_hex = hex_byte( val ).
    ELSEIF val < 2048.
      lv_hex = hex_byte( 192 + val DIV 64 ) && hex_byte( 128 + val MOD 64 ).
    ELSEIF val < 65536.
      lv_hex = hex_byte( 224 + val DIV 4096 ) && hex_byte( 128 + ( val DIV 64 ) MOD 64 )
            && hex_byte( 128 + val MOD 64 ).
    ELSE.
      lv_hex = hex_byte( 240 + val DIV 262144 ) && hex_byte( 128 + ( val DIV 4096 ) MOD 64 )
            && hex_byte( 128 + ( val DIV 64 ) MOD 64 ) && hex_byte( 128 + val MOD 64 ).
    ENDIF.
    result = zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_hex( lv_hex ) ).

  ENDMETHOD.

  METHOD escape.

    DATA lv_from TYPE i.
    DATA lv_pos TYPE i.
    DATA lv_char TYPE string.
    DATA lv_off TYPE i.
    DATA temp21 TYPE string.
    DATA lv_val LIKE temp21.
    DATA lv_len TYPE i.

    init( ).
    temp21 = val.
    lv_val = temp21.
    lv_len = strlen( lv_val ).
    result = `"`.
    WHILE lv_pos < lv_len.
      lv_char = substring( val = lv_val off = lv_pos len = 1 ).
      IF lv_char = `"` OR lv_char = `\` OR gv_control CS lv_char.
        result = result && substring( val = lv_val off = lv_from len = lv_pos - lv_from ).
        IF lv_char = `"`.
          result = result && `\"`.
        ELSEIF lv_char = `\`.
          result = result && `\\`.
        ELSEIF lv_char = gv_lf.
          result = result && `\n`.
        ELSEIF lv_char = gv_cr.
          result = result && `\r`.
        ELSEIF lv_char = gv_tab.
          result = result && `\t`.
        ELSE.
          lv_off = find( val = gv_control sub = lv_char ).
          result = result && `\u00` && to_lower( hex_byte( lv_off ) ).
        ENDIF.
        lv_from = lv_pos + 1.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.
    result = result && substring( val = lv_val off = lv_from len = lv_len - lv_from ) && `"`.

  ENDMETHOD.

  METHOD parse.

    init( ).
    CREATE OBJECT result.
    result->mv_json = json.
    result->mv_len = strlen( result->mv_json ).
    result->skip_space( ).
    result->read_value( parent   = 0
                        position = 0
                        depth    = 0 ).
    result->skip_space( ).
    IF result->mv_pos < result->mv_len.
      result->fail( `text after the end of the value` ).
    ENDIF.

  ENDMETHOD.

  METHOD fail.

    RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
      EXPORTING
        val = |JSON: { val } at offset { mv_pos }|.

  ENDMETHOD.

  METHOD skip_space.

    WHILE mv_pos < mv_len.
      IF gv_space NS substring( val = mv_json off = mv_pos len = 1 ).
        RETURN.
      ENDIF.
      mv_pos = mv_pos + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD add_node.
    DATA temp22 TYPE zabaputil_cl_util_jsch_json=>ty_s_node.

    result = lines( mt_node ) + 1.
    CLEAR temp22.
    temp22-id = result.
    temp22-parent = parent.
    temp22-kind = kind.
    temp22-member_name = member_name.
    temp22-position = position.
    INSERT temp22 INTO TABLE mt_node.

  ENDMETHOD.

  METHOD read_value.

    DATA lv_char TYPE string.
        FIELD-SYMBOLS <temp23> LIKE LINE OF mt_node.
        DATA temp24 LIKE sy-tabix.
          FIELD-SYMBOLS <temp25> LIKE LINE OF mt_node.
          DATA temp26 LIKE sy-tabix.
          FIELD-SYMBOLS <temp27> LIKE LINE OF mt_node.
          DATA temp28 LIKE sy-tabix.
        FIELD-SYMBOLS <temp29> LIKE LINE OF mt_node.
        DATA temp30 LIKE sy-tabix.

    " deeper than this is no document but an attack on the stack
    IF depth > 1000.
      fail( `nested too deep` ).
    ENDIF.
    IF mv_pos >= mv_len.
      fail( `a value is missing` ).
    ENDIF.

    lv_char = substring( val = mv_json off = mv_pos len = 1 ).
    CASE lv_char.
      WHEN `{`.
        result = add_node( parent      = parent
                           kind        = c_kind-object
                           member_name = member_name
                           position    = position ).
        read_object( id    = result
                     depth = depth ).
      WHEN `[`.
        result = add_node( parent      = parent
                           kind        = c_kind-array
                           member_name = member_name
                           position    = position ).
        read_array( id    = result
                    depth = depth ).
      WHEN `"`.
        result = add_node( parent      = parent
                           kind        = c_kind-string
                           member_name = member_name
                           position    = position ).
        temp24 = sy-tabix.
        READ TABLE mt_node INDEX result ASSIGNING <temp23>.
        sy-tabix = temp24.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        <temp23>-value = read_string( ).
      WHEN `t` OR `f`.
        result = add_node( parent      = parent
                           kind        = c_kind-boolean
                           member_name = member_name
                           position    = position ).
        IF lv_char = `t`.
          read_literal( `true` ).
          temp26 = sy-tabix.
          READ TABLE mt_node INDEX result ASSIGNING <temp25>.
          sy-tabix = temp26.
          IF sy-subrc <> 0.
            ASSERT 1 = 0.
          ENDIF.
          <temp25>-value = `true`.
        ELSE.
          read_literal( `false` ).
          temp28 = sy-tabix.
          READ TABLE mt_node INDEX result ASSIGNING <temp27>.
          sy-tabix = temp28.
          IF sy-subrc <> 0.
            ASSERT 1 = 0.
          ENDIF.
          <temp27>-value = `false`.
        ENDIF.
      WHEN `n`.
        result = add_node( parent      = parent
                           kind        = c_kind-null
                           member_name = member_name
                           position    = position ).
        read_literal( `null` ).
      WHEN OTHERS.
        IF lv_char <> `-` AND c_digits NS lv_char.
          fail( |unexpected character { lv_char }| ).
        ENDIF.
        result = add_node( parent      = parent
                           kind        = c_kind-number
                           member_name = member_name
                           position    = position ).
        temp30 = sy-tabix.
        READ TABLE mt_node INDEX result ASSIGNING <temp29>.
        sy-tabix = temp30.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        <temp29>-value = read_number( ).
    ENDCASE.

  ENDMETHOD.

  METHOD read_object.

    DATA lt_child TYPE ty_t_id.
    DATA lv_name TYPE string.
    DATA lv_child TYPE i.
      DATA lv_name_pos LIKE mv_pos.
      DATA temp31 TYPE zabaputil_cl_util_jsch_json=>ty_s_member.
      DATA temp1 TYPE string.
    FIELD-SYMBOLS <temp32> LIKE LINE OF mt_node.
    DATA temp33 LIKE sy-tabix.

    " behind the {
    mv_pos = mv_pos + 1.
    skip_space( ).
    IF mv_pos < mv_len AND substring( val = mv_json off = mv_pos len = 1 ) = `}`.
      mv_pos = mv_pos + 1.
      RETURN.
    ENDIF.

    DO.
      IF mv_pos >= mv_len OR substring( val = mv_json off = mv_pos len = 1 ) <> `"`.
        fail( `a member name is missing` ).
      ENDIF.
      lv_name_pos = mv_pos.
      lv_name = read_string( ).
      skip_space( ).
      IF mv_pos >= mv_len OR substring( val = mv_json off = mv_pos len = 1 ) <> `:`.
        fail( `a colon is missing` ).
      ENDIF.
      mv_pos = mv_pos + 1.
      skip_space( ).
      lv_child = read_value( parent      = id
                             member_name = lv_name
                             position    = lines( lt_child )
                             depth       = depth + 1 ).
      CLEAR temp31.
      temp31-parent = id.
      temp31-member_name = lv_name.
      temp31-id = lv_child.
      INSERT temp31 INTO TABLE mt_member.
      IF sy-subrc <> 0.
        mv_pos = lv_name_pos.
        fail( |the member name { escape( lv_name ) } occurs twice| ).
      ENDIF.
      INSERT lv_child INTO TABLE lt_child.
      skip_space( ).
      IF mv_pos >= mv_len.
        fail( `the object is not closed` ).
      ENDIF.
      temp1 = substring( val = mv_json off = mv_pos len = 1 ).
      CASE temp1.
        WHEN `,`.
          mv_pos = mv_pos + 1.
          skip_space( ).
        WHEN `}`.
          mv_pos = mv_pos + 1.
          EXIT.
        WHEN OTHERS.
          fail( `a comma or } is missing` ).
      ENDCASE.
    ENDDO.
    temp33 = sy-tabix.
    READ TABLE mt_node INDEX id ASSIGNING <temp32>.
    sy-tabix = temp33.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp32>-t_child = lt_child.

  ENDMETHOD.

  METHOD read_array.

    DATA lt_child TYPE ty_t_id.
    DATA lv_child TYPE i.
      DATA temp1 TYPE string.
    FIELD-SYMBOLS <temp34> LIKE LINE OF mt_node.
    DATA temp35 LIKE sy-tabix.

    " behind the [
    mv_pos = mv_pos + 1.
    skip_space( ).
    IF mv_pos < mv_len AND substring( val = mv_json off = mv_pos len = 1 ) = `]`.
      mv_pos = mv_pos + 1.
      RETURN.
    ENDIF.

    DO.
      lv_child = read_value( parent   = id
                             position = lines( lt_child )
                             depth    = depth + 1 ).
      INSERT lv_child INTO TABLE lt_child.
      skip_space( ).
      IF mv_pos >= mv_len.
        fail( `the array is not closed` ).
      ENDIF.
      temp1 = substring( val = mv_json off = mv_pos len = 1 ).
      CASE temp1.
        WHEN `,`.
          mv_pos = mv_pos + 1.
          skip_space( ).
        WHEN `]`.
          mv_pos = mv_pos + 1.
          EXIT.
        WHEN OTHERS.
          fail( `a comma or ] is missing` ).
      ENDCASE.
    ENDDO.
    temp35 = sy-tabix.
    READ TABLE mt_node INDEX id ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp34>-t_child = lt_child.

  ENDMETHOD.

  METHOD read_string.

    DATA lv_char TYPE string.
    DATA lv_from TYPE i.
    DATA lv_code TYPE i.
    DATA lv_low TYPE i.
              DATA lv_back LIKE mv_pos.

    " behind the opening quote
    mv_pos = mv_pos + 1.
    lv_from = mv_pos.
    DO.
      IF mv_pos >= mv_len.
        fail( `the string is not closed` ).
      ENDIF.
      lv_char = substring( val = mv_json off = mv_pos len = 1 ).
      IF lv_char = `"`.
        result = result && substring( val = mv_json off = lv_from len = mv_pos - lv_from ).
        mv_pos = mv_pos + 1.
        RETURN.
      ELSEIF lv_char = `\`.
        result = result && substring( val = mv_json off = lv_from len = mv_pos - lv_from ).
        mv_pos = mv_pos + 1.
        IF mv_pos >= mv_len.
          fail( `the string is not closed` ).
        ENDIF.
        lv_char = substring( val = mv_json off = mv_pos len = 1 ).
        mv_pos = mv_pos + 1.
        CASE lv_char.
          WHEN `"` OR `\` OR `/`.
            result = result && lv_char.
          WHEN `b`.
            result = result && gv_bs.
          WHEN `f`.
            result = result && gv_ff.
          WHEN `n`.
            result = result && gv_lf.
          WHEN `r`.
            result = result && gv_cr.
          WHEN `t`.
            result = result && gv_tab.
          WHEN `u`.
            lv_code = read_hex4( ).
            " a high surrogate followed by a low one is one code point;
            " a surrogate alone becomes U+FFFD
            IF lv_code >= 55296 AND lv_code <= 56319
                AND mv_pos + 6 <= mv_len
                AND substring( val = mv_json off = mv_pos len = 2 ) = `\u`.
              lv_back = mv_pos.
              mv_pos = mv_pos + 2.
              lv_low = read_hex4( ).
              IF lv_low >= 56320 AND lv_low <= 57343.
                lv_code = 65536 + ( lv_code - 55296 ) * 1024 + ( lv_low - 56320 ).
              ELSE.
                mv_pos = lv_back.
              ENDIF.
            ENDIF.
            result = result && char_by_code_point( lv_code ).
          WHEN OTHERS.
            mv_pos = mv_pos - 1.
            fail( |the escape \\{ lv_char } is not JSON| ).
        ENDCASE.
        lv_from = mv_pos.
      ELSEIF gv_control CS lv_char.
        fail( `a control character in a string must be escaped` ).
      ELSE.
        mv_pos = mv_pos + 1.
      ENDIF.
    ENDDO.

  ENDMETHOD.

  METHOD read_hex4.

    DATA lv_digit TYPE i.

    IF mv_pos + 4 > mv_len.
      fail( `\u needs four hexadecimal digits` ).
    ENDIF.
    DO 4 TIMES.
      lv_digit = find( val = c_hex sub = to_upper( substring( val = mv_json off = mv_pos len = 1 ) ) ).
      IF lv_digit < 0.
        fail( `\u needs four hexadecimal digits` ).
      ENDIF.
      result = result * 16 + lv_digit.
      mv_pos = mv_pos + 1.
    ENDDO.

  ENDMETHOD.

  METHOD read_number.

    DATA lv_char TYPE string.

    DATA lv_from LIKE mv_pos.
    lv_from = mv_pos.
    IF substring( val = mv_json off = mv_pos len = 1 ) = `-`.
      mv_pos = mv_pos + 1.
    ENDIF.

    " the integer part: 0 alone, or digits without a leading 0
    IF mv_pos < mv_len AND substring( val = mv_json off = mv_pos len = 1 ) = `0`.
      mv_pos = mv_pos + 1.
    ELSEIF read_digits( ) = 0.
      fail( `a number needs a digit` ).
    ENDIF.

    IF mv_pos < mv_len.
      lv_char = substring( val = mv_json off = mv_pos len = 1 ).
      IF lv_char = `.`.
        mv_pos = mv_pos + 1.
        IF read_digits( ) = 0.
          fail( `a digit must follow the decimal point` ).
        ENDIF.
      ENDIF.
    ENDIF.

    IF mv_pos < mv_len.
      lv_char = substring( val = mv_json off = mv_pos len = 1 ).
      IF lv_char = `e` OR lv_char = `E`.
        mv_pos = mv_pos + 1.
        IF mv_pos < mv_len.
          lv_char = substring( val = mv_json off = mv_pos len = 1 ).
          IF lv_char = `+` OR lv_char = `-`.
            mv_pos = mv_pos + 1.
          ENDIF.
        ENDIF.
        IF read_digits( ) = 0.
          fail( `the exponent needs a digit` ).
        ENDIF.
      ENDIF.
    ENDIF.

    result = substring( val = mv_json off = lv_from len = mv_pos - lv_from ).

  ENDMETHOD.

  METHOD read_digits.

    WHILE mv_pos < mv_len.
      IF c_digits NS substring( val = mv_json off = mv_pos len = 1 ).
        RETURN.
      ENDIF.
      mv_pos = mv_pos + 1.
      result = result + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD read_literal.

    DATA lv_len TYPE i.
    lv_len = strlen( val ).
    IF mv_pos + lv_len > mv_len OR substring( val = mv_json off = mv_pos len = lv_len ) <> val.
      fail( |{ val } expected| ).
    ENDIF.
    mv_pos = mv_pos + lv_len.

  ENDMETHOD.

  METHOD kind.
      FIELD-SYMBOLS <temp36> LIKE LINE OF mt_node.
      DATA temp37 LIKE sy-tabix.

    IF id >= 1 AND id <= lines( mt_node ).
      temp37 = sy-tabix.
      READ TABLE mt_node INDEX id ASSIGNING <temp36>.
      sy-tabix = temp37.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result = <temp36>-kind.
    ENDIF.

  ENDMETHOD.

  METHOD value.
      FIELD-SYMBOLS <temp38> LIKE LINE OF mt_node.
      DATA temp39 LIKE sy-tabix.

    IF id >= 1 AND id <= lines( mt_node ).
      temp39 = sy-tabix.
      READ TABLE mt_node INDEX id ASSIGNING <temp38>.
      sy-tabix = temp39.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result = <temp38>-value.
    ENDIF.

  ENDMETHOD.

  METHOD children.
      FIELD-SYMBOLS <temp40> LIKE LINE OF mt_node.
      DATA temp41 LIKE sy-tabix.

    IF id >= 1 AND id <= lines( mt_node ).
      temp41 = sy-tabix.
      READ TABLE mt_node INDEX id ASSIGNING <temp40>.
      sy-tabix = temp41.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result = <temp40>-t_child.
    ENDIF.

  ENDMETHOD.

  METHOD member.

    DATA temp42 TYPE string.
    DATA lv_name LIKE temp42.
    FIELD-SYMBOLS <ls_member> TYPE zabaputil_cl_util_jsch_json=>ty_s_member.
    temp42 = member_name.
    lv_name = temp42.
    READ TABLE mt_member WITH KEY parent = id member_name = lv_name ASSIGNING <ls_member>.
    IF sy-subrc = 0.
      result = <ls_member>-id.
    ENDIF.

  ENDMETHOD.

  METHOD pointer.

    DATA lv_id TYPE i.
    DATA lv_token TYPE string.
      FIELD-SYMBOLS <ls_node> TYPE zabaputil_cl_util_jsch_json=>ty_s_node.
      FIELD-SYMBOLS <temp43> LIKE LINE OF mt_node.
      DATA temp44 LIKE sy-tabix.

    lv_id = id.
    WHILE lv_id > 1 AND lv_id <= lines( mt_node ).
      READ TABLE mt_node INDEX lv_id ASSIGNING <ls_node>.
      temp44 = sy-tabix.
      READ TABLE mt_node INDEX <ls_node>-parent ASSIGNING <temp43>.
      sy-tabix = temp44.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      IF <temp43>-kind = c_kind-array.
        lv_token = |{ <ls_node>-position }|.
      ELSE.
        lv_token = replace( val = <ls_node>-member_name sub = `~` with = `~0` occ = 0 ).
        lv_token = replace( val = lv_token sub = `/` with = `~1` occ = 0 ).
      ENDIF.
      result = `/` && lv_token && result.
      lv_id = <ls_node>-parent.
    ENDWHILE.

  ENDMETHOD.

  METHOD resolve.

    DATA lt_token TYPE string_table.
    DATA lv_token TYPE string.
    DATA lt_child TYPE ty_t_id.

    DATA temp45 TYPE string.
    DATA lv_pointer LIKE temp45.
            DATA temp46 TYPE i.
            DATA lv_index TYPE i.
              FIELD-SYMBOLS <temp47> LIKE LINE OF lt_child.
              DATA temp48 LIKE sy-tabix.
    temp45 = pointer.
    lv_pointer = temp45.
    result = from.
    IF lv_pointer IS INITIAL.
      RETURN.
    ENDIF.
    IF substring( val = lv_pointer len = 1 ) <> `/`.
      result = 0.
      RETURN.
    ENDIF.

    SPLIT substring( val = lv_pointer off = 1 ) AT `/` INTO TABLE lt_token.
    " SPLIT drops a last empty token: `/a/` names the member `` of a
    IF substring( val = lv_pointer off = strlen( lv_pointer ) - 1 ) = `/`.
      INSERT `` INTO TABLE lt_token.
    ENDIF.

    LOOP AT lt_token INTO lv_token.
      lv_token = replace( val = lv_token sub = `~1` with = `/` occ = 0 ).
      lv_token = replace( val = lv_token sub = `~0` with = `~` occ = 0 ).
      CASE kind( result ).
        WHEN c_kind-object.
          result = member( id          = result
                           member_name = lv_token ).
        WHEN c_kind-array.
          IF lv_token IS INITIAL OR lv_token CN c_digits
              OR ( strlen( lv_token ) > 1 AND substring( val = lv_token len = 1 ) = `0` )
              OR strlen( lv_token ) > 9.
            result = 0.
          ELSE.
            lt_child = children( result ).
            temp46 = lv_token.
            lv_index = temp46 + 1.
            IF lv_index > lines( lt_child ).
              result = 0.
            ELSE.
              temp48 = sy-tabix.
              READ TABLE lt_child INDEX lv_index ASSIGNING <temp47>.
              sy-tabix = temp48.
              IF sy-subrc <> 0.
                ASSERT 1 = 0.
              ENDIF.
              result = <temp47>.
            ENDIF.
          ENDIF.
        WHEN OTHERS.
          result = 0.
      ENDCASE.
      IF result = 0.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD serialize.

    DATA lv_sep TYPE string.
        DATA temp49 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA lv_child LIKE LINE OF temp49.
          FIELD-SYMBOLS <temp50> LIKE LINE OF mt_node.
          DATA temp51 LIKE sy-tabix.
        DATA temp52 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        FIELD-SYMBOLS <temp53> LIKE LINE OF mt_node.
        DATA temp54 LIKE sy-tabix.

    CASE kind( id ).
      WHEN c_kind-object.
        result = `{`.
        temp49 = children( id ).
        LOOP AT temp49 INTO lv_child.
          temp51 = sy-tabix.
          READ TABLE mt_node INDEX lv_child ASSIGNING <temp50>.
          sy-tabix = temp51.
          IF sy-subrc <> 0.
            ASSERT 1 = 0.
          ENDIF.
          result = result && lv_sep && escape( <temp50>-member_name ) && `:` && serialize( lv_child ).
          lv_sep = `,`.
        ENDLOOP.
        result = result && `}`.
      WHEN c_kind-array.
        result = `[`.
        temp52 = children( id ).
        LOOP AT temp52 INTO lv_child.
          result = result && lv_sep && serialize( lv_child ).
          lv_sep = `,`.
        ENDLOOP.
        result = result && `]`.
      WHEN c_kind-string.
        temp54 = sy-tabix.
        READ TABLE mt_node INDEX id ASSIGNING <temp53>.
        sy-tabix = temp54.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        result = escape( <temp53>-value ).
      WHEN c_kind-null.
        result = `null`.
      WHEN OTHERS.
        result = value( id ).
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
