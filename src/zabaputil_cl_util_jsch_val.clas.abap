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
    "! the document, a keyword with a value the schema gets wrong.
    "! @parameter instance | the document
    "! @parameter result   | the errors; empty when the document is valid
    METHODS validate
      IMPORTING
        !instance     TYPE REF TO zabaputil_cl_util_jsch_json
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_jsch_result=>ty_t_error.

    "! The schema resources found, by their URI. Never raises.
    "! @parameter result | the resources; the root always under the empty URI and, with a $id, under that too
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

    TYPES:
      "! A $ref being followed: its target and the value
      BEGIN OF ty_s_active,
        doc  TYPE i,
        node TYPE i,
        inst TYPE i,
      END OF ty_s_active.
    TYPES ty_t_active TYPE HASHED TABLE OF ty_s_active WITH UNIQUE KEY doc node inst.

    "! The references being followed - the same target for the same value
    "! twice is a loop that consumes nothing
    DATA mt_active TYPE ty_t_active.
    CLASS-DATA gv_ascii TYPE string.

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

    "! A subschema applied to a value: the errors join the outcome, which is
    "! invalid when the subschema failed
    METHODS apply
      IMPORTING
        at   TYPE ty_s_at
        node TYPE i
        inst TYPE i
        path TYPE string
      EXPORTING
        sub  TYPE ty_s_eval
      CHANGING
        eval TYPE ty_s_eval.

    "! The annotations of a subschema that passed join the outcome
    CLASS-METHODS merge
      IMPORTING
        !from TYPE ty_s_eval
      CHANGING
        eval  TYPE ty_s_eval.

    "! Whether a pattern of patternProperties matches a name; a pattern the
    "! engine cannot read raises as an error of the schema
    METHODS name_matches
      IMPORTING
        at            TYPE ty_s_at
        pattern       TYPE i
        !name         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! properties, patternProperties, additionalProperties, propertyNames
    METHODS kw_properties
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! prefixItems, items, contains, minContains, maxContains
    METHODS kw_items
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! allOf, anyOf, oneOf, not
    METHODS kw_logic
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! if, then, else
    METHODS kw_conditional
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! $ref
    METHODS kw_ref
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! What is known of a schema node; for a node the index did not reach
    "! (a $ref into an unknown keyword) that of the nearest one it did
    METHODS info
      IMPORTING
        doc           TYPE i
        node          TYPE i
      RETURNING
        VALUE(result) TYPE ty_s_info.

    "! The schema node a URI names: a resource, a JSON Pointer inside it
    METHODS lookup
      IMPORTING
        at            TYPE ty_s_at
        uri           TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_active.

    "! The value of a keyword of the schema node; 0 when it is not there
    METHODS keyword
      IMPORTING
        at            TYPE ty_s_at
        !name         TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! type
    METHODS kw_type
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! enum and const
    METHODS kw_enum_const
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! multipleOf, maximum, exclusiveMaximum, minimum, exclusiveMinimum
    METHODS kw_number
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! maxLength, minLength, pattern
    METHODS kw_string
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! maxItems, minItems, uniqueItems
    METHODS kw_array
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! maxProperties, minProperties, required
    METHODS kw_object
      IMPORTING
        at   TYPE ty_s_at
      CHANGING
        eval TYPE ty_s_eval.

    "! A value as one text per JSON value: equal values (1 and 1.0, objects
    "! with their members in another order) give the same text
    METHODS canonical
      IMPORTING
        doc           TYPE REF TO zabaputil_cl_util_jsch_json
        id            TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The length of a string in Unicode code points
    CLASS-METHODS code_points
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! A number of the schema, normalised; raises when it is no number
    METHODS schema_number
      IMPORTING
        at            TYPE ty_s_at
        id            TYPE i
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_jsch_num=>ty_s_num.

    "! A non-negative integer of the schema (maxLength, minItems, ...)
    METHODS schema_count
      IMPORTING
        at            TYPE ty_s_at
        id            TYPE i
      RETURNING
        VALUE(result) TYPE i.

    "! Raises for a keyword whose value the schema gets wrong
    METHODS fail_schema
      IMPORTING
        at      TYPE ty_s_at
        id      TYPE i
        message TYPE string.

    "! A token of a JSON Pointer: ~ as ~0, / as ~1
    CLASS-METHODS token
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_val IMPLEMENTATION.

  METHOD constructor.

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
           base     = ``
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
    CLEAR mt_active.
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
                               message = `the schema false allows no value`
                     CHANGING  eval    = result ).
        ENDIF.
        RETURN.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-object.
        kw_ref( EXPORTING at   = at
                CHANGING  eval = result ).
        kw_type( EXPORTING at   = at
                 CHANGING  eval = result ).
        kw_enum_const( EXPORTING at   = at
                       CHANGING  eval = result ).
        CASE mo_inst->kind( at-inst ).
          WHEN zabaputil_cl_util_jsch_json=>c_kind-number.
            kw_number( EXPORTING at   = at
                       CHANGING  eval = result ).
          WHEN zabaputil_cl_util_jsch_json=>c_kind-string.
            kw_string( EXPORTING at   = at
                       CHANGING  eval = result ).
          WHEN zabaputil_cl_util_jsch_json=>c_kind-array.
            kw_array( EXPORTING at   = at
                      CHANGING  eval = result ).
            kw_items( EXPORTING at   = at
                      CHANGING  eval = result ).
          WHEN zabaputil_cl_util_jsch_json=>c_kind-object.
            kw_object( EXPORTING at   = at
                       CHANGING  eval = result ).
            kw_properties( EXPORTING at   = at
                           CHANGING  eval = result ).
        ENDCASE.
        kw_logic( EXPORTING at   = at
                  CHANGING  eval = result ).
        kw_conditional( EXPORTING at   = at
                        CHANGING  eval = result ).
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
    DATA(ls_info) = info( doc  = doc
                          node = node ).
    DATA(lv_pointer) = lo_doc->pointer( node ).
    DATA(lv_root) = lo_doc->pointer( ls_info-resource ).
    result = ls_info-base && `#` && substring( val = lv_pointer off = strlen( lv_root ) ).

  ENDMETHOD.

  METHOD apply.

    sub = eval( VALUE #( doc  = at-doc
                         node = node
                         inst = inst
                         path = path ) ).
    IF sub-valid = abap_false.
      eval-valid = abap_false.
      INSERT LINES OF sub-t_error INTO TABLE eval-t_error.
    ENDIF.

  ENDMETHOD.

  METHOD merge.

    " one by one: INSERT LINES OF a name the table has already dumps
    LOOP AT from-t_prop INTO DATA(lv_name).
      INSERT lv_name INTO TABLE eval-t_prop.
    ENDLOOP.
    LOOP AT from-t_item INTO DATA(lv_item).
      INSERT lv_item INTO TABLE eval-t_item.
    ENDLOOP.
    IF from-all_items = abap_true.
      eval-all_items = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD name_matches.

    DATA(lv_pattern) = mt_doc[ at-doc ]->mt_node[ pattern ]-member_name.
    TRY.
        result = zabaputil_cl_util_jsch_regex=>search( pattern = lv_pattern
                                                       text    = name ).
      CATCH zabaputil_cx_util_jsch_error INTO DATA(lx_error).
        fail_schema( at      = at
                     id      = pattern
                     message = |the pattern cannot be evaluated: { lx_error->get_text( ) }| ).
    ENDTRY.

  ENDMETHOD.

  METHOD kw_properties.

    DATA lv_matched TYPE abap_bool.
    DATA lv_sub TYPE i.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_properties) = keyword( at   = at
                                   name = `properties` ).
    DATA(lv_patterns) = keyword( at   = at
                                 name = `patternProperties` ).
    DATA(lv_additional) = keyword( at   = at
                                   name = `additionalProperties` ).
    DATA(lv_names) = keyword( at   = at
                              name = `propertyNames` ).
    IF lv_properties = 0 AND lv_patterns = 0 AND lv_additional = 0 AND lv_names = 0.
      RETURN.
    ENDIF.

    LOOP AT mo_inst->children( at-inst ) INTO DATA(lv_member).
      DATA(lv_name) = mo_inst->mt_node[ lv_member ]-member_name.
      lv_matched = abap_false.

      IF lv_properties <> 0.
        lv_sub = lo_doc->member( id          = lv_properties
                                 member_name = lv_name ).
        IF lv_sub <> 0.
          lv_matched = abap_true.
          INSERT lv_name INTO TABLE eval-t_prop.
          apply( EXPORTING at   = at
                           node = lv_sub
                           inst = lv_member
                           path = |{ at-path }/properties/{ token( lv_name ) }|
                 CHANGING  eval = eval ).
        ENDIF.
      ENDIF.

      IF lv_patterns <> 0.
        LOOP AT lo_doc->children( lv_patterns ) INTO DATA(lv_pattern).
          IF name_matches( at      = at
                           pattern = lv_pattern
                           name    = lv_name ) = abap_true.
            lv_matched = abap_true.
            INSERT lv_name INTO TABLE eval-t_prop.
            apply( EXPORTING at   = at
                             node = lv_pattern
                             inst = lv_member
                             path = |{ at-path }/patternProperties/{ token( lo_doc->mt_node[ lv_pattern ]-member_name ) }|
                   CHANGING  eval = eval ).
          ENDIF.
        ENDLOOP.
      ENDIF.

      IF lv_additional <> 0 AND lv_matched = abap_false.
        INSERT lv_name INTO TABLE eval-t_prop.
        apply( EXPORTING at   = at
                         node = lv_additional
                         inst = lv_member
                         path = |{ at-path }/additionalProperties|
               CHANGING  eval = eval ).
      ENDIF.

      IF lv_names <> 0.
        " the name as a string of its own: a document of one value, the
        " errors placed at the member
        DATA(lo_keep) = mo_inst.
        " the references being followed belong to the values of the document
        DATA(lt_keep) = mt_active.
        CLEAR mt_active.
        mo_inst = zabaputil_cl_util_jsch_json=>parse( zabaputil_cl_util_jsch_json=>escape( lv_name ) ).
        DATA(ls_name) = eval( VALUE #( doc  = at-doc
                                       node = lv_names
                                       inst = 1
                                       path = |{ at-path }/propertyNames| ) ).
        mo_inst = lo_keep.
        mt_active = lt_keep.
        IF ls_name-valid = abap_false.
          eval-valid = abap_false.
          LOOP AT ls_name-t_error INTO DATA(ls_error).
            ls_error-instance_location = mo_inst->pointer( lv_member ).
            ls_error-message = |property name { zabaputil_cl_util_jsch_json=>escape( lv_name ) }: { ls_error-message }|.
            INSERT ls_error INTO TABLE eval-t_error.
          ENDLOOP.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD kw_items.

    DATA lv_position TYPE i.
    DATA lv_count TYPE i.
    DATA lv_min TYPE i VALUE 1.
    DATA lv_max TYPE i VALUE -1.
    DATA ls_item TYPE ty_s_eval.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lt_item) = mo_inst->children( at-inst ).
    DATA(lv_prefix) = keyword( at   = at
                               name = `prefixItems` ).
    DATA(lv_items) = keyword( at   = at
                              name = `items` ).
    DATA(lv_contains) = keyword( at   = at
                                 name = `contains` ).

    DATA(lt_prefix) = lo_doc->children( lv_prefix ).
    LOOP AT lt_item INTO DATA(lv_item).
      lv_position = sy-tabix - 1.
      IF lv_position < lines( lt_prefix ).
        INSERT lv_position INTO TABLE eval-t_item.
        apply( EXPORTING at   = at
                         node = lt_prefix[ lv_position + 1 ]
                         inst = lv_item
                         path = |{ at-path }/prefixItems/{ lv_position }|
               CHANGING  eval = eval ).
      ELSEIF lv_items <> 0.
        apply( EXPORTING at   = at
                         node = lv_items
                         inst = lv_item
                         path = |{ at-path }/items|
               CHANGING  eval = eval ).
      ENDIF.
    ENDLOOP.
    IF lv_items <> 0.
      eval-all_items = abap_true.
    ENDIF.

    IF lv_contains = 0.
      RETURN.
    ENDIF.

    " contains: how many items match - the items that do not are no error
    LOOP AT lt_item INTO lv_item.
      lv_position = sy-tabix - 1.
      ls_item = eval( VALUE #( doc  = at-doc
                               node = lv_contains
                               inst = lv_item
                               path = |{ at-path }/contains| ) ).
      IF ls_item-valid = abap_true.
        lv_count = lv_count + 1.
        INSERT lv_position INTO TABLE eval-t_item.
      ENDIF.
    ENDLOOP.

    DATA(lv_min_id) = keyword( at   = at
                               name = `minContains` ).
    IF lv_min_id <> 0.
      lv_min = schema_count( at = at
                             id = lv_min_id ).
    ENDIF.
    DATA(lv_max_id) = keyword( at   = at
                               name = `maxContains` ).
    IF lv_max_id <> 0.
      lv_max = schema_count( at = at
                             id = lv_max_id ).
    ENDIF.

    IF lv_count < lv_min.
      add_error( EXPORTING at      = at
                           keyword = COND #( WHEN lv_min_id <> 0 THEN `minContains` ELSE `contains` )
                           message = |{ lv_count } items match contains, fewer than { lv_min }|
                 CHANGING  eval    = eval ).
    ENDIF.
    IF lv_max >= 0 AND lv_count > lv_max.
      add_error( EXPORTING at      = at
                           keyword = `maxContains`
                           message = |{ lv_count } items match contains, more than { lv_max }|
                 CHANGING  eval    = eval ).
    ENDIF.

  ENDMETHOD.

  METHOD kw_logic.

    DATA lv_valid TYPE i.
    DATA lt_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    DATA ls_sub TYPE ty_s_eval.
    DATA ls_one TYPE ty_s_eval.
    DATA lt_valid TYPE string_table.

    DATA(lo_doc) = mt_doc[ at-doc ].

    DATA(lv_id) = keyword( at   = at
                           name = `allOf` ).
    IF lv_id <> 0.
      LOOP AT lo_doc->children( lv_id ) INTO DATA(lv_sub).
        apply( EXPORTING at   = at
                         node = lv_sub
                         inst = at-inst
                         path = |{ at-path }/allOf/{ sy-tabix - 1 }|
               IMPORTING sub  = ls_sub
               CHANGING  eval = eval ).
        IF ls_sub-valid = abap_true.
          merge( EXPORTING from = ls_sub
                 CHANGING  eval = eval ).
        ENDIF.
      ENDLOOP.
    ENDIF.

    " anyOf and oneOf evaluate every subschema: the annotations of each one
    " that passes count
    lv_id = keyword( at   = at
                     name = `anyOf` ).
    IF lv_id <> 0.
      CLEAR: lv_valid, lt_error.
      LOOP AT lo_doc->children( lv_id ) INTO lv_sub.
        ls_sub = eval( VALUE #( doc  = at-doc
                                node = lv_sub
                                inst = at-inst
                                path = |{ at-path }/anyOf/{ sy-tabix - 1 }| ) ).
        IF ls_sub-valid = abap_true.
          lv_valid = lv_valid + 1.
          merge( EXPORTING from = ls_sub
                 CHANGING  eval = eval ).
        ELSE.
          INSERT LINES OF ls_sub-t_error INTO TABLE lt_error.
        ENDIF.
      ENDLOOP.
      IF lv_valid = 0.
        add_error( EXPORTING at      = at
                             keyword = `anyOf`
                             message = `the value matches none of the schemas of anyOf`
                   CHANGING  eval    = eval ).
        INSERT LINES OF lt_error INTO TABLE eval-t_error.
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `oneOf` ).
    IF lv_id <> 0.
      CLEAR: lv_valid, lt_error, lt_valid.
      LOOP AT lo_doc->children( lv_id ) INTO lv_sub.
        " sy-tabix is taken before the evaluation, which loops itself
        DATA(lv_index) = sy-tabix - 1.
        ls_sub = eval( VALUE #( doc  = at-doc
                                node = lv_sub
                                inst = at-inst
                                path = |{ at-path }/oneOf/{ lv_index }| ) ).
        IF ls_sub-valid = abap_true.
          lv_valid = lv_valid + 1.
          ls_one = ls_sub.
          INSERT |{ lv_index }| INTO TABLE lt_valid.
        ELSE.
          INSERT LINES OF ls_sub-t_error INTO TABLE lt_error.
        ENDIF.
      ENDLOOP.
      IF lv_valid = 1.
        merge( EXPORTING from = ls_one
               CHANGING  eval = eval ).
      ELSEIF lv_valid = 0.
        add_error( EXPORTING at      = at
                             keyword = `oneOf`
                             message = `the value matches none of the schemas of oneOf`
                   CHANGING  eval    = eval ).
        INSERT LINES OF lt_error INTO TABLE eval-t_error.
      ELSE.
        add_error( EXPORTING at      = at
                             keyword = `oneOf`
                             message = |the value matches more than one schema of oneOf: { concat_lines_of( table = lt_valid sep = `, ` ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `not` ).
    IF lv_id <> 0.
      ls_sub = eval( VALUE #( doc  = at-doc
                              node = lv_id
                              inst = at-inst
                              path = |{ at-path }/not| ) ).
      IF ls_sub-valid = abap_true.
        add_error( EXPORTING at      = at
                             keyword = `not`
                             message = `the value matches the schema of not`
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD kw_conditional.

    DATA ls_sub TYPE ty_s_eval.

    DATA(lv_if) = keyword( at   = at
                           name = `if` ).
    IF lv_if = 0.
      RETURN.
    ENDIF.

    " the outcome of if is no error of its own - it picks then or else
    DATA(ls_if) = eval( VALUE #( doc  = at-doc
                                 node = lv_if
                                 inst = at-inst
                                 path = |{ at-path }/if| ) ).
    IF ls_if-valid = abap_true.
      merge( EXPORTING from = ls_if
             CHANGING  eval = eval ).
      DATA(lv_then) = keyword( at   = at
                               name = `then` ).
      IF lv_then <> 0.
        apply( EXPORTING at   = at
                         node = lv_then
                         inst = at-inst
                         path = |{ at-path }/then|
               IMPORTING sub  = ls_sub
               CHANGING  eval = eval ).
      ENDIF.
    ELSE.
      DATA(lv_else) = keyword( at   = at
                               name = `else` ).
      IF lv_else <> 0.
        apply( EXPORTING at   = at
                         node = lv_else
                         inst = at-inst
                         path = |{ at-path }/else|
               IMPORTING sub  = ls_sub
               CHANGING  eval = eval ).
      ENDIF.
    ENDIF.
    IF ls_sub-valid = abap_true.
      merge( EXPORTING from = ls_sub
             CHANGING  eval = eval ).
    ENDIF.

  ENDMETHOD.

  METHOD info.

    DATA lv_node TYPE i.

    lv_node = node.
    WHILE lv_node > 0.
      ASSIGN mt_info[ doc = doc node = lv_node ] TO FIELD-SYMBOL(<ls_info>).
      IF sy-subrc = 0.
        result = <ls_info>.
        result-node = node.
        RETURN.
      ENDIF.
      lv_node = mt_doc[ doc ]->mt_node[ lv_node ]-parent.
    ENDWHILE.
    result = VALUE #( doc      = doc
                      node     = node
                      resource = 1 ).

  ENDMETHOD.

  METHOD lookup.

    DATA(lv_resource) = zabaputil_cl_util_jsch_uri=>without_fragment( uri ).
    DATA(lv_fragment) = zabaputil_cl_util_jsch_uri=>fragment( uri ).

    ASSIGN mt_resource[ uri = lv_resource ] TO FIELD-SYMBOL(<ls_resource>).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The reference { uri } at { absolute( doc  = at-doc
                                                     node = at-node ) } names no schema that is known|.
    ENDIF.

    result-doc = <ls_resource>-doc.
    IF lv_fragment IS INITIAL.
      result-node = <ls_resource>-node.
    ELSEIF substring( val = lv_fragment len = 1 ) = `/`.
      result-node = mt_doc[ result-doc ]->resolve( pointer = lv_fragment
                                                   from    = <ls_resource>-node ).
    ENDIF.
    IF result-node = 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The reference { uri } at { absolute( doc  = at-doc
                                                     node = at-node ) } names nothing in the schema|.
    ENDIF.

  ENDMETHOD.

  METHOD kw_ref.

    DATA ls_sub TYPE ty_s_eval.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_ref) = keyword( at   = at
                            name = `$ref` ).
    IF lv_ref = 0.
      RETURN.
    ENDIF.
    IF lo_doc->kind( lv_ref ) <> zabaputil_cl_util_jsch_json=>c_kind-string.
      fail_schema( at      = at
                   id      = lv_ref
                   message = `$ref is a string` ).
    ENDIF.

    " the reference against the base URI of the schema it is in
    DATA(lv_uri) = zabaputil_cl_util_jsch_uri=>resolve( base      = info( doc  = at-doc
                                                                           node = at-node )-base
                                                        reference = lo_doc->value( lv_ref ) ).
    DATA(ls_target) = lookup( at  = at
                              uri = lv_uri ).
    ls_target-inst = at-inst.

    INSERT ls_target INTO TABLE mt_active.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The reference { lv_uri } loops without consuming the document|.
    ENDIF.
    TRY.
        ls_sub = eval( VALUE #( doc  = ls_target-doc
                                node = ls_target-node
                                inst = at-inst
                                path = |{ at-path }/$ref| ) ).
      CLEANUP.
        DELETE TABLE mt_active FROM ls_target.
    ENDTRY.
    DELETE TABLE mt_active FROM ls_target.

    IF ls_sub-valid = abap_true.
      merge( EXPORTING from = ls_sub
             CHANGING  eval = eval ).
    ELSE.
      eval-valid = abap_false.
      INSERT LINES OF ls_sub-t_error INTO TABLE eval-t_error.
    ENDIF.

  ENDMETHOD.

  METHOD keyword.

    result = mt_doc[ at-doc ]->member( id          = at-node
                                       member_name = name ).

  ENDMETHOD.

  METHOD fail_schema.

    RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
      EXPORTING
        val = |The schema is wrong at { absolute( doc  = at-doc
                                                  node = id ) }: { message }|.

  ENDMETHOD.

  METHOD schema_number.

    IF mt_doc[ at-doc ]->kind( id ) <> zabaputil_cl_util_jsch_json=>c_kind-number.
      fail_schema( at      = at
                   id      = id
                   message = `a number is expected` ).
    ENDIF.
    result = zabaputil_cl_util_jsch_num=>normalize( mt_doc[ at-doc ]->value( id ) ).

  ENDMETHOD.

  METHOD schema_count.

    DATA(ls_num) = schema_number( at = at
                                  id = id ).
    IF ls_num-neg = abap_true OR zabaputil_cl_util_jsch_num=>is_integer( ls_num ) = abap_false.
      fail_schema( at      = at
                   id      = id
                   message = `a non-negative integer is expected` ).
    ENDIF.
    " ten digits or more: no string, array or object is that long - the
    " largest i stands for it
    IF strlen( ls_num-digits ) + ls_num-exp > 9.
      result = 2147483647.
      RETURN.
    ENDIF.
    result = ls_num-digits.
    DO ls_num-exp TIMES.
      result = result * 10.
    ENDDO.

  ENDMETHOD.

  METHOD code_points.

    IF gv_ascii IS INITIAL.
      DO 128 TIMES.
        gv_ascii = gv_ascii && zabaputil_cl_util_jsch_json=>char_by_code_point( sy-index - 1 ).
      ENDDO.
    ENDIF.
    IF val CO gv_ascii.
      result = strlen( val ).
    ELSE.
      " a character beyond U+FFFF is two units of the string, one code point
      result = lines( zabaputil_cl_util_jsch_context=>c_get_codepoints( val ) ).
    ENDIF.

  ENDMETHOD.

  METHOD canonical.

    DATA lt_member TYPE string_table.

    CASE doc->kind( id ).
      WHEN zabaputil_cl_util_jsch_json=>c_kind-object.
        LOOP AT doc->children( id ) INTO DATA(lv_child).
          INSERT zabaputil_cl_util_jsch_json=>escape( doc->mt_node[ lv_child ]-member_name ) && `:`
                 && canonical( doc = doc
                               id  = lv_child ) INTO TABLE lt_member.
        ENDLOOP.
        SORT lt_member.
        result = `{` && concat_lines_of( table = lt_member sep = `,` ) && `}`.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-array.
        LOOP AT doc->children( id ) INTO lv_child.
          INSERT canonical( doc = doc
                            id  = lv_child ) INTO TABLE lt_member.
        ENDLOOP.
        result = `[` && concat_lines_of( table = lt_member sep = `,` ) && `]`.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-number.
        result = zabaputil_cl_util_jsch_num=>canonical( zabaputil_cl_util_jsch_num=>normalize( doc->value( id ) ) ).
      WHEN OTHERS.
        result = doc->serialize( id ).
    ENDCASE.

  ENDMETHOD.

  METHOD kw_type.

    DATA lt_type TYPE string_table.
    DATA lv_ok TYPE abap_bool.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_type) = keyword( at   = at
                             name = `type` ).
    IF lv_type = 0.
      RETURN.
    ENDIF.

    CASE lo_doc->kind( lv_type ).
      WHEN zabaputil_cl_util_jsch_json=>c_kind-string.
        INSERT lo_doc->value( lv_type ) INTO TABLE lt_type.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-array.
        LOOP AT lo_doc->children( lv_type ) INTO DATA(lv_item).
          INSERT lo_doc->value( lv_item ) INTO TABLE lt_type.
        ENDLOOP.
      WHEN OTHERS.
        fail_schema( at      = at
                     id      = lv_type
                     message = `type is a string or an array of strings` ).
    ENDCASE.

    DATA(lv_kind) = mo_inst->kind( at-inst ).
    LOOP AT lt_type INTO DATA(lv_name).
      IF lv_name = lv_kind.
        lv_ok = abap_true.
      ELSEIF lv_name = `integer` AND lv_kind = zabaputil_cl_util_jsch_json=>c_kind-number.
        " an integer is a number without a fraction - 1.0 is one
        lv_ok = zabaputil_cl_util_jsch_num=>is_integer( zabaputil_cl_util_jsch_num=>normalize( mo_inst->value( at-inst ) ) ).
      ENDIF.
      IF lv_ok = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

    add_error( EXPORTING at      = at
                         keyword = `type`
                         message = |{ lv_kind } is not of type { concat_lines_of( table = lt_type sep = ` or ` ) }|
               CHANGING  eval    = eval ).

  ENDMETHOD.

  METHOD kw_enum_const.

    DATA lv_value TYPE string.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_const) = keyword( at   = at
                              name = `const` ).
    DATA(lv_enum) = keyword( at   = at
                             name = `enum` ).
    IF lv_const = 0 AND lv_enum = 0.
      RETURN.
    ENDIF.
    lv_value = canonical( doc = mo_inst
                          id  = at-inst ).

    IF lv_const <> 0 AND lv_value <> canonical( doc = lo_doc
                                                id  = lv_const ).
      add_error( EXPORTING at      = at
                           keyword = `const`
                           message = |{ mo_inst->serialize( at-inst ) } is not { lo_doc->serialize( lv_const ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

    IF lv_enum <> 0.
      IF lo_doc->kind( lv_enum ) <> zabaputil_cl_util_jsch_json=>c_kind-array.
        fail_schema( at      = at
                     id      = lv_enum
                     message = `enum is an array` ).
      ENDIF.
      LOOP AT lo_doc->children( lv_enum ) INTO DATA(lv_item).
        IF lv_value = canonical( doc = lo_doc
                                 id  = lv_item ).
          RETURN.
        ENDIF.
      ENDLOOP.
      add_error( EXPORTING at      = at
                           keyword = `enum`
                           message = |{ mo_inst->serialize( at-inst ) } is not one of { lo_doc->serialize( lv_enum ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

  ENDMETHOD.

  METHOD kw_number.

    DATA lv_id TYPE i.
    DATA lv_cmp TYPE i.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(ls_value) = zabaputil_cl_util_jsch_num=>normalize( mo_inst->value( at-inst ) ).
    DATA(lv_text) = mo_inst->value( at-inst ).

    lv_id = keyword( at   = at
                     name = `multipleOf` ).
    IF lv_id <> 0.
      DATA(ls_divisor) = schema_number( at = at
                                        id = lv_id ).
      IF ls_divisor-neg = abap_true OR ls_divisor-digits IS INITIAL.
        fail_schema( at      = at
                     id      = lv_id
                     message = `multipleOf is greater than 0` ).
      ENDIF.
      IF zabaputil_cl_util_jsch_num=>is_multiple( val     = ls_value
                                                  divisor = ls_divisor ) = abap_false.
        add_error( EXPORTING at      = at
                             keyword = `multipleOf`
                             message = |{ lv_text } is not a multiple of { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `maximum` ).
    IF lv_id <> 0.
      lv_cmp = zabaputil_cl_util_jsch_num=>compare( a = ls_value
                                                    b = schema_number( at = at
                                                                       id = lv_id ) ).
      IF lv_cmp > 0.
        add_error( EXPORTING at      = at
                             keyword = `maximum`
                             message = |{ lv_text } is greater than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `exclusiveMaximum` ).
    IF lv_id <> 0.
      lv_cmp = zabaputil_cl_util_jsch_num=>compare( a = ls_value
                                                    b = schema_number( at = at
                                                                       id = lv_id ) ).
      IF lv_cmp >= 0.
        add_error( EXPORTING at      = at
                             keyword = `exclusiveMaximum`
                             message = |{ lv_text } is not less than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `minimum` ).
    IF lv_id <> 0.
      lv_cmp = zabaputil_cl_util_jsch_num=>compare( a = ls_value
                                                    b = schema_number( at = at
                                                                       id = lv_id ) ).
      IF lv_cmp < 0.
        add_error( EXPORTING at      = at
                             keyword = `minimum`
                             message = |{ lv_text } is less than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `exclusiveMinimum` ).
    IF lv_id <> 0.
      lv_cmp = zabaputil_cl_util_jsch_num=>compare( a = ls_value
                                                    b = schema_number( at = at
                                                                       id = lv_id ) ).
      IF lv_cmp <= 0.
        add_error( EXPORTING at      = at
                             keyword = `exclusiveMinimum`
                             message = |{ lv_text } is not greater than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD kw_string.

    DATA lv_id TYPE i.
    DATA lv_found TYPE abap_bool.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_value) = mo_inst->value( at-inst ).

    lv_id = keyword( at   = at
                     name = `maxLength` ).
    IF lv_id <> 0.
      DATA(lv_length) = code_points( lv_value ).
      IF lv_length > schema_count( at = at
                                   id = lv_id ).
        add_error( EXPORTING at      = at
                             keyword = `maxLength`
                             message = |the string has { lv_length } characters, more than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `minLength` ).
    IF lv_id <> 0.
      lv_length = code_points( lv_value ).
      IF lv_length < schema_count( at = at
                                   id = lv_id ).
        add_error( EXPORTING at      = at
                             keyword = `minLength`
                             message = |the string has { lv_length } characters, fewer than { lo_doc->value( lv_id ) }|
                   CHANGING  eval    = eval ).
      ENDIF.
    ENDIF.

    lv_id = keyword( at   = at
                     name = `pattern` ).
    IF lv_id <> 0.
      IF lo_doc->kind( lv_id ) <> zabaputil_cl_util_jsch_json=>c_kind-string.
        fail_schema( at      = at
                     id      = lv_id
                     message = `pattern is a string` ).
      ENDIF.
      " a pattern the engine cannot read fails the keyword - the document
      " is not reported valid for a check that did not run
      TRY.
          lv_found = zabaputil_cl_util_jsch_regex=>search( pattern = lo_doc->value( lv_id )
                                                           text    = lv_value ).
          IF lv_found = abap_false.
            add_error( EXPORTING at      = at
                                 keyword = `pattern`
                                 message = |does not match the pattern { lo_doc->value( lv_id ) }|
                       CHANGING  eval    = eval ).
          ENDIF.
        CATCH zabaputil_cx_util_jsch_error INTO DATA(lx_error).
          add_error( EXPORTING at      = at
                               keyword = `pattern`
                               message = |the pattern cannot be evaluated: { lx_error->get_text( ) }|
                     CHANGING  eval    = eval ).
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD kw_array.

    DATA lv_id TYPE i.
    DATA lt_seen TYPE ty_t_name.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lt_item) = mo_inst->children( at-inst ).

    lv_id = keyword( at   = at
                     name = `maxItems` ).
    IF lv_id <> 0 AND lines( lt_item ) > schema_count( at = at
                                                       id = lv_id ).
      add_error( EXPORTING at      = at
                           keyword = `maxItems`
                           message = |the array has { lines( lt_item ) } items, more than { lo_doc->value( lv_id ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

    lv_id = keyword( at   = at
                     name = `minItems` ).
    IF lv_id <> 0 AND lines( lt_item ) < schema_count( at = at
                                                       id = lv_id ).
      add_error( EXPORTING at      = at
                           keyword = `minItems`
                           message = |the array has { lines( lt_item ) } items, fewer than { lo_doc->value( lv_id ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

    lv_id = keyword( at   = at
                     name = `uniqueItems` ).
    IF lv_id <> 0 AND lo_doc->value( lv_id ) = `true`.
      LOOP AT lt_item INTO DATA(lv_item).
        INSERT canonical( doc = mo_inst
                          id  = lv_item ) INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          add_error( EXPORTING at      = at
                               keyword = `uniqueItems`
                               message = |the item { mo_inst->serialize( lv_item ) } occurs more than once|
                     CHANGING  eval    = eval ).
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD kw_object.

    DATA lv_id TYPE i.

    DATA(lo_doc) = mt_doc[ at-doc ].
    DATA(lv_count) = lines( mo_inst->children( at-inst ) ).

    lv_id = keyword( at   = at
                     name = `maxProperties` ).
    IF lv_id <> 0 AND lv_count > schema_count( at = at
                                               id = lv_id ).
      add_error( EXPORTING at      = at
                           keyword = `maxProperties`
                           message = |the object has { lv_count } properties, more than { lo_doc->value( lv_id ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

    lv_id = keyword( at   = at
                     name = `minProperties` ).
    IF lv_id <> 0 AND lv_count < schema_count( at = at
                                               id = lv_id ).
      add_error( EXPORTING at      = at
                           keyword = `minProperties`
                           message = |the object has { lv_count } properties, fewer than { lo_doc->value( lv_id ) }|
                 CHANGING  eval    = eval ).
    ENDIF.

    lv_id = keyword( at   = at
                     name = `required` ).
    IF lv_id <> 0.
      IF lo_doc->kind( lv_id ) <> zabaputil_cl_util_jsch_json=>c_kind-array.
        fail_schema( at      = at
                     id      = lv_id
                     message = `required is an array of strings` ).
      ENDIF.
      LOOP AT lo_doc->children( lv_id ) INTO DATA(lv_name).
        IF mo_inst->member( id          = at-inst
                            member_name = lo_doc->value( lv_name ) ) = 0.
          add_error( EXPORTING at      = at
                               keyword = `required`
                               message = |the required property { zabaputil_cl_util_jsch_json=>escape( lo_doc->value( lv_name ) ) } is missing|
                     CHANGING  eval    = eval ).
        ENDIF.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD token.

    result = replace( val = val sub = `~` with = `~0` occ = 0 ).
    result = replace( val = result sub = `/` with = `~1` occ = 0 ).

  ENDMETHOD.

ENDCLASS.
