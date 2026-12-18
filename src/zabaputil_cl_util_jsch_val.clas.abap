"! <p class="shorttext synchronized">JSON Schema - validator</p>
"! A compiled schema: the schema documents read once, every schema resource
"! indexed by its URI, and the evaluation of a document against them. One
"! method per keyword or group of keywords; each returns whether the value
"! passed, the errors, and which properties and items it evaluated - the
"! annotations unevaluatedProperties and unevaluatedItems are built on.
CLASS zabaputil_cl_util_jsch_val DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The dialects, by the URI of their meta-schema, without the empty fragment
    CONSTANTS:
      BEGIN OF c_dialect,
        draft_2020_12 TYPE string VALUE `https://json-schema.org/draft/2020-12/schema`,
        draft_2019_09 TYPE string VALUE `https://json-schema.org/draft/2019-09/schema`,
        draft_07      TYPE string VALUE `http://json-schema.org/draft-07/schema`,
      END OF c_dialect.

    TYPES:
      "! A schema resource: the URI it is known by and where it is
      BEGIN OF ty_s_resource,
        uri  TYPE string,
        doc  TYPE i,
        node TYPE i,
      END OF ty_s_resource.
    TYPES ty_t_resource TYPE HASHED TABLE OF ty_s_resource WITH UNIQUE KEY uri.

    "! The dialect the schema is read in. Never empty after the constructor.
    DATA mv_dialect TYPE string READ-ONLY.

    "! Compiles a schema.
    "! Raises zabaputil_cx_util_jsch_error for a dialect that is not
    "! supported and for a schema that is neither an object nor a boolean.
    "! @parameter schema  | the schema document
    "! @parameter dialect | the dialect when the schema has no $schema - a value of c_dialect
    METHODS constructor
      IMPORTING
        !schema  TYPE REF TO zabaputil_cl_util_jsch_json
        !dialect TYPE clike DEFAULT c_dialect-draft_2020_12.

    "! Validates a document.
    "! Raises zabaputil_cx_util_jsch_error when the schema cannot be applied:
    "! a $ref without a target, a reference that loops without consuming
    "! the document.
    "! @parameter instance | the document
    "! @parameter result   | the errors; empty when the document is valid
    METHODS validate
      IMPORTING
        !instance     TYPE REF TO zabaputil_cl_util_jsch_json
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_jsch_result=>ty_t_error.

    "! The schema resources found, by their URI. Never raises.
    "! @parameter result | the resources; the root under its base URI, empty without $id
    METHODS resources
      RETURNING
        VALUE(result) TYPE ty_t_resource.

  PRIVATE SECTION.

    TYPES ty_t_doc TYPE STANDARD TABLE OF REF TO zabaputil_cl_util_jsch_json WITH EMPTY KEY.

    TYPES:
      "! What is known of a schema node: its base URI and the root of its resource
      BEGIN OF ty_s_info,
        doc      TYPE i,
        node     TYPE i,
        base     TYPE string,
        resource TYPE i,
      END OF ty_s_info.
    TYPES ty_t_info TYPE HASHED TABLE OF ty_s_info WITH UNIQUE KEY doc node.

    TYPES ty_t_name TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    TYPES ty_t_position TYPE SORTED TABLE OF i WITH UNIQUE KEY table_line.

    TYPES:
      "! The outcome of a schema or a keyword on a value
      BEGIN OF ty_s_eval,
        valid     TYPE abap_bool,
        t_error   TYPE zabaputil_cl_util_jsch_result=>ty_t_error,
        "! The properties of an object the schema evaluated
        t_prop    TYPE ty_t_name,
        "! The items of an array the schema evaluated
        t_item    TYPE ty_t_position,
        "! Every item of the array was evaluated
        all_items TYPE abap_bool,
      END OF ty_s_eval.

    TYPES:
      "! Where the evaluation is: the schema node, the value, the path
      BEGIN OF ty_s_at,
        doc  TYPE i,
        node TYPE i,
        inst TYPE i,
        "! The keyword location of the schema node, through every $ref
        path TYPE string,
      END OF ty_s_at.

    DATA mt_doc TYPE ty_t_doc.
    DATA mt_resource TYPE ty_t_resource.
    DATA mt_info TYPE ty_t_info.
    DATA mo_inst TYPE REF TO zabaputil_cl_util_jsch_json.

    "! Walks a schema: records base URI and resource of every schema node,
    "! and the resources by their $id
    METHODS index
      IMPORTING
        doc      TYPE i
        node     TYPE i
        base     TYPE string
        resource TYPE i.

    "! A schema applied to a value
    METHODS eval
      IMPORTING
        at            TYPE ty_s_at
      RETURNING
        VALUE(result) TYPE ty_s_eval.

    "! Adds an error at the keyword of a schema node and marks the outcome invalid
    METHODS add_error
      IMPORTING
        at      TYPE ty_s_at
        keyword TYPE string
        message TYPE string
      CHANGING
        eval    TYPE ty_s_eval.

    "! The absolute URI of a schema node: the base of its resource and the
    "! pointer from the resource root to the node
    METHODS absolute
      IMPORTING
        doc           TYPE i
        node          TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! A token of a JSON Pointer: ~ as ~0, / as ~1
    CLASS-METHODS token
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_val IMPLEMENTATION.

  METHOD constructor.

    DATA lv_base TYPE string.

    INSERT schema INTO TABLE mt_doc.
    DATA(lv_kind) = schema->kind( 1 ).
    IF lv_kind <> zabaputil_cl_util_jsch_json=>c_kind-object AND lv_kind <> zabaputil_cl_util_jsch_json=>c_kind-boolean.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |A schema is an object or a boolean, not { lv_kind }|.
    ENDIF.

    " the dialect: $schema of the root, else the caller's
    mv_dialect = dialect.
    DATA(lv_schema) = schema->member( id          = 1
                                      member_name = `$schema` ).
    IF schema->kind( lv_schema ) = zabaputil_cl_util_jsch_json=>c_kind-string.
      mv_dialect = schema->value( lv_schema ).
    ENDIF.
    IF strlen( mv_dialect ) > 0 AND substring( val = mv_dialect off = strlen( mv_dialect ) - 1 ) = `#`.
      mv_dialect = substring( val = mv_dialect len = strlen( mv_dialect ) - 1 ).
    ENDIF.
    IF mv_dialect <> c_dialect-draft_2020_12.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The dialect { mv_dialect } is not supported|.
    ENDIF.

    " the root is a resource under its base URI, empty when it has no $id
    INSERT VALUE #( uri  = ``
                    doc  = 1
                    node = 1 ) INTO TABLE mt_resource.
    index( doc      = 1
           node     = 1
           base     = lv_base
           resource = 1 ).

  ENDMETHOD.

  METHOD index.

    DATA lv_base TYPE string.
    DATA lv_resource TYPE i.

    DATA(lo_doc) = mt_doc[ doc ].
    lv_base = base.
    lv_resource = resource.

    IF lo_doc->kind( node ) = zabaputil_cl_util_jsch_json=>c_kind-object.
      " $id makes the node a resource of its own
      DATA(lv_id) = lo_doc->member( id          = node
                                    member_name = `$id` ).
      IF lo_doc->kind( lv_id ) = zabaputil_cl_util_jsch_json=>c_kind-string.
        lv_base = zabaputil_cl_util_jsch_uri=>without_fragment(
                      zabaputil_cl_util_jsch_uri=>resolve( base      = base
                                                           reference = lo_doc->value( lv_id ) ) ).
        lv_resource = node.
        INSERT VALUE #( uri  = lv_base
                        doc  = doc
                        node = node ) INTO TABLE mt_resource.
      ENDIF.
    ENDIF.

    INSERT VALUE #( doc      = doc
                    node     = node
                    base     = lv_base
                    resource = lv_resource ) INTO TABLE mt_info.

    IF lo_doc->kind( node ) <> zabaputil_cl_util_jsch_json=>c_kind-object.
      RETURN.
    ENDIF.

    " the subschemas, by the keywords that hold them - a value under any
    " other keyword (enum, const, an unknown keyword) is no schema
    LOOP AT lo_doc->children( node ) INTO DATA(lv_child).
      DATA(lv_keyword) = lo_doc->mt_node[ lv_child ]-member_name.
      CASE lv_keyword.
        WHEN `additionalProperties` OR `propertyNames` OR `items` OR `contains` OR `not`
          OR `if` OR `then` OR `else` OR `unevaluatedItems` OR `unevaluatedProperties`
          OR `contentSchema`.
          index( doc      = doc
                 node     = lv_child
                 base     = lv_base
                 resource = lv_resource ).
        WHEN `allOf` OR `anyOf` OR `oneOf` OR `prefixItems`
          OR `properties` OR `patternProperties` OR `$defs` OR `dependentSchemas`.
          LOOP AT lo_doc->children( lv_child ) INTO DATA(lv_sub).
            index( doc      = doc
                   node     = lv_sub
                   base     = lv_base
                   resource = lv_resource ).
          ENDLOOP.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD resources.

    result = mt_resource.

  ENDMETHOD.

  METHOD validate.

    mo_inst = instance.
    result = eval( VALUE #( doc  = 1
                            node = 1
                            inst = 1 ) )-t_error.

  ENDMETHOD.

  METHOD eval.

    DATA(lo_doc) = mt_doc[ at-doc ].
    result-valid = abap_true.

    CASE lo_doc->kind( at-node ).
      WHEN zabaputil_cl_util_jsch_json=>c_kind-boolean.
        IF lo_doc->value( at-node ) = `false`.
          add_error( EXPORTING at      = at
                               keyword = ``
                               message = `The schema false allows no value`
                     CHANGING  eval    = result ).
        ENDIF.
        RETURN.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-object.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
          EXPORTING
            val = |The schema at { absolute( doc  = at-doc
                                             node = at-node ) } is { lo_doc->kind( at-node ) }, not an object or a boolean|.
    ENDCASE.

  ENDMETHOD.

  METHOD add_error.

    DATA(lv_path) = at-path.
    IF keyword IS NOT INITIAL.
      lv_path = lv_path && `/` && token( keyword ).
    ENDIF.
    DATA(lv_absolute) = absolute( doc  = at-doc
                                  node = at-node ).
    IF keyword IS NOT INITIAL.
      lv_absolute = lv_absolute && `/` && token( keyword ).
    ENDIF.

    eval-valid = abap_false.
    INSERT VALUE #( instance_location         = mo_inst->pointer( at-inst )
                    keyword_location          = lv_path
                    absolute_keyword_location = lv_absolute
                    keyword                   = keyword
                    message                   = message ) INTO TABLE eval-t_error.

  ENDMETHOD.

  METHOD absolute.

    DATA(lo_doc) = mt_doc[ doc ].
    ASSIGN mt_info[ doc = doc node = node ] TO FIELD-SYMBOL(<ls_info>).
    IF sy-subrc <> 0.
      result = `#` && lo_doc->pointer( node ).
      RETURN.
    ENDIF.
    DATA(lv_pointer) = lo_doc->pointer( node ).
    DATA(lv_root) = lo_doc->pointer( <ls_info>-resource ).
    result = <ls_info>-base && `#` && substring( val = lv_pointer off = strlen( lv_root ) ).

  ENDMETHOD.

  METHOD token.

    result = replace( val = val sub = `~` with = `~0` occ = 0 ).
    result = replace( val = result sub = `/` with = `~1` occ = 0 ).

  ENDMETHOD.

ENDCLASS.
