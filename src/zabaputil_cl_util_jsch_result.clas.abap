"! <p class="shorttext synchronized">JSON Schema - result</p>
"! What a validation found: whether the document is valid and, if not, the
"! errors - each with its place in the document, the keyword of the schema
"! that failed and a message.
CLASS zabaputil_cl_util_jsch_result DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! One error
      BEGIN OF ty_s_error,
        "! JSON Pointer to the value in the document: /address/city; empty for the root
        instance_location         TYPE string,
        "! JSON Pointer of the keyword along the evaluation path, through
        "! every $ref: /properties/address/$ref/required
        keyword_location          TYPE string,
        "! The absolute URI of the keyword: the base URI of the schema
        "! resource it is in and the JSON Pointer inside it -
        "! https://example.com/a.json#/$defs/b/required; #/required in a
        "! schema without $id
        absolute_keyword_location TYPE string,
        "! The keyword that failed: required
        keyword                   TYPE string,
        "! A text a person can read
        message                   TYPE string,
      END OF ty_s_error.
    TYPES ty_t_error TYPE STANDARD TABLE OF ty_s_error WITH EMPTY KEY.

    "! A result with the errors found - none means the document is valid.
    "! @parameter t_error | the errors, in the order they were found
    METHODS constructor
      IMPORTING
        t_error TYPE ty_t_error OPTIONAL.

    "! Whether the document is valid. Never raises.
    "! @parameter result | abap_true when no error was found
    METHODS is_valid
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The errors. Never raises.
    "! @parameter result | the errors, in the order they were found; empty for a valid document
    METHODS errors
      RETURNING
        VALUE(result) TYPE ty_t_error.

    "! The errors as lines of text - location, keyword location and message.
    "! Never raises.
    "! @parameter result | one line per error: /vat_id (/properties/vat_id/pattern): the message
    METHODS messages
      RETURNING
        VALUE(result) TYPE string_table.

  PRIVATE SECTION.

    DATA mt_error TYPE ty_t_error.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_result IMPLEMENTATION.

  METHOD constructor.

    mt_error = t_error.

  ENDMETHOD.

  METHOD is_valid.

    result = xsdbool( mt_error IS INITIAL ).

  ENDMETHOD.

  METHOD errors.

    result = mt_error.

  ENDMETHOD.

  METHOD messages.

    LOOP AT mt_error INTO DATA(ls_error).
      INSERT |{ COND #( WHEN ls_error-instance_location IS INITIAL THEN `/` ELSE ls_error-instance_location ) } | &&
             |({ ls_error-keyword_location }): { ls_error-message }| INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
