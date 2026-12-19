"! <p class="shorttext synchronized">JSON Schema - compile and validate</p>
"! The facade of the JSON Schema classes. create( ) reads and compiles a
"! schema once; the object it returns validates any number of documents.
"! <br/>
"! DATA(lo_schema) = zabaputil_cl_util_jsch=&gt;create( `{"type":"object"}` ).<br/>
"! DATA(lo_result) = lo_schema-&gt;validate( `{"name":"ACME GmbH"}` ).
CLASS zabaputil_cl_util_jsch DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    "! The name of the package, for a caller that asks what is installed
    CONSTANTS product TYPE string VALUE `abap-json-schema`.

    "! The dialects, by the URI of their meta-schema
    CONSTANTS:
      BEGIN OF c_dialect,
        draft_2020_12 TYPE string VALUE `https://json-schema.org/draft/2020-12/schema`,
      END OF c_dialect.

    "! Reads and compiles a schema.
    "! Raises zabaputil_cx_util_jsch_error for a schema that is no JSON, that
    "! is neither an object nor a boolean, and for a dialect that is not
    "! supported.
    "! @parameter schema  | the schema as JSON text
    "! @parameter dialect | the dialect of a schema without $schema - a value of c_dialect
    "! @parameter result  | the compiled schema
    CLASS-METHODS create
      IMPORTING
        !schema       TYPE clike
        !dialect      TYPE clike DEFAULT c_dialect-draft_2020_12
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_jsch.

    "! Validates a document against the schema.
    "! Raises zabaputil_cx_util_jsch_error for a document that is no JSON and
    "! when the schema cannot be applied: a $ref without a target or one that
    "! loops without consuming the document, a keyword with a value the
    "! schema gets wrong (a negative maxLength, a pattern of
    "! patternProperties the engine cannot read).
    "! @parameter json   | the document as JSON text
    "! @parameter result | the result: is_valid( ), errors( )
    METHODS validate
      IMPORTING
        json          TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_jsch_result.

    "! Whether a document is valid against the schema - validate( ) without
    "! the errors. Raises as validate( ) does.
    "! @parameter json   | the document as JSON text
    "! @parameter result | abap_true when the document is valid
    METHODS is_valid
      IMPORTING
        json          TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

  PRIVATE SECTION.

    DATA mo_val TYPE REF TO zabaputil_cl_util_jsch_val.

ENDCLASS.


CLASS zabaputil_cl_util_jsch IMPLEMENTATION.

  METHOD create.

    CREATE OBJECT result.
    CREATE OBJECT result->mo_val EXPORTING schema = zabaputil_cl_util_jsch_json=>parse( schema ) dialect = dialect.

  ENDMETHOD.

  METHOD validate.

    CREATE OBJECT result EXPORTING T_ERROR = mo_val->validate( zabaputil_cl_util_jsch_json=>parse( json ) ).

  ENDMETHOD.

  METHOD is_valid.

    result = validate( json )->is_valid( ).

  ENDMETHOD.

ENDCLASS.
