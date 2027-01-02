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

    TYPES ty_t_doc TYPE STANDARD TABLE OF REF TO zabaputil_cl_util_jsch_json WITH DEFAULT KEY.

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
    DATA lv_kind TYPE string.
    DATA lv_schema TYPE i.
    DATA temp9 TYPE zabaputil_cl_util_jsch_val=>ty_s_resource.

    INSERT schema INTO TABLE mt_doc.
    lv_kind = schema->kind( 1 ).
    IF lv_kind <> zabaputil_cl_util_jsch_json=>c_kind-object AND lv_kind <> zabaputil_cl_util_jsch_json=>c_kind-boolean.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |A schema is an object or a boolean, not { lv_kind }|.
    ENDIF.

    " the dialect: $schema of the root, else the caller's
    mv_dialect = dialect.
    lv_schema = schema->member( id          = 1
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
    CLEAR temp9.
    temp9-uri = ``.
    temp9-doc = 1.
    temp9-node = 1.
    INSERT temp9 INTO TABLE mt_resource.
    index( doc      = 1
           node     = 1
           base     = ``
           resource = 1 ).

  ENDMETHOD.

  METHOD index.

    DATA lv_base TYPE string.
    DATA lv_resource TYPE i.

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp7> LIKE LINE OF mt_doc.
    DATA temp8 LIKE sy-tabix.
      DATA lv_id TYPE i.
        DATA temp10 TYPE zabaputil_cl_util_jsch_val=>ty_s_resource.
    DATA temp11 TYPE zabaputil_cl_util_jsch_val=>ty_s_info.
    DATA temp12 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    DATA lv_child LIKE LINE OF temp12.
      DATA lv_keyword TYPE zabaputil_cl_util_jsch_json=>ty_s_node-member_name.
      FIELD-SYMBOLS <temp9> LIKE LINE OF lo_doc->mt_node.
      DATA temp14 LIKE sy-tabix.
          DATA temp13 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
          DATA lv_sub LIKE LINE OF temp13.
    temp8 = sy-tabix.
    READ TABLE mt_doc INDEX doc ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp7>.
    lv_base = base.
    lv_resource = resource.

    IF lo_doc->kind( node ) = zabaputil_cl_util_jsch_json=>c_kind-object.
      " $id makes the node a resource of its own
      lv_id = lo_doc->member( id          = node
                                    member_name = `$id` ).
      IF lo_doc->kind( lv_id ) = zabaputil_cl_util_jsch_json=>c_kind-string.
        lv_base = zabaputil_cl_util_jsch_uri=>without_fragment(
                      zabaputil_cl_util_jsch_uri=>resolve( base      = base
                                                           reference = lo_doc->value( lv_id ) ) ).
        lv_resource = node.
        CLEAR temp10.
        temp10-uri = lv_base.
        temp10-doc = doc.
        temp10-node = node.
        INSERT temp10 INTO TABLE mt_resource.
      ENDIF.
    ENDIF.

    CLEAR temp11.
    temp11-doc = doc.
    temp11-node = node.
    temp11-base = lv_base.
    temp11-resource = lv_resource.
    INSERT temp11 INTO TABLE mt_info.

    IF lo_doc->kind( node ) <> zabaputil_cl_util_jsch_json=>c_kind-object.
      RETURN.
    ENDIF.

    " the subschemas, by the keywords that hold them - a value under any
    " other keyword (enum, const, an unknown keyword) is no schema
    temp12 = lo_doc->children( node ).
    LOOP AT temp12 INTO lv_child.
      temp14 = sy-tabix.
      READ TABLE lo_doc->mt_node INDEX lv_child ASSIGNING <temp9>.
      sy-tabix = temp14.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      lv_keyword = <temp9>-member_name.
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
          temp13 = lo_doc->children( lv_child ).
          LOOP AT temp13 INTO lv_sub.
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
    DATA temp14 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.

    mo_inst = instance.
    CLEAR mt_active.
    CLEAR temp14.
    temp14-doc = 1.
    temp14-node = 1.
    temp14-inst = 1.
    result = eval( temp14 )-t_error.

  ENDMETHOD.

  METHOD eval.

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp15> LIKE LINE OF mt_doc.
    DATA temp16 LIKE sy-tabix.
    temp16 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp15>.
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

    DATA lv_path LIKE at-path.
    DATA lv_absolute TYPE string.
    DATA temp15 TYPE zabaputil_cl_util_jsch_result=>ty_s_error.
    lv_path = at-path.
    IF keyword IS NOT INITIAL.
      lv_path = lv_path && `/` && token( keyword ).
    ENDIF.
    lv_absolute = absolute( doc  = at-doc
                                  node = at-node ).
    IF keyword IS NOT INITIAL.
      lv_absolute = lv_absolute && `/` && token( keyword ).
    ENDIF.

    eval-valid = abap_false.
    CLEAR temp15.
    temp15-instance_location = mo_inst->pointer( at-inst ).
    temp15-keyword_location = lv_path.
    temp15-absolute_keyword_location = lv_absolute.
    temp15-keyword = keyword.
    temp15-message = message.
    INSERT temp15 INTO TABLE eval-t_error.

  ENDMETHOD.

  METHOD absolute.

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp17> LIKE LINE OF mt_doc.
    DATA temp18 LIKE sy-tabix.
    DATA ls_info TYPE zabaputil_cl_util_jsch_val=>ty_s_info.
    DATA lv_pointer TYPE string.
    DATA lv_root TYPE string.
    temp18 = sy-tabix.
    READ TABLE mt_doc INDEX doc ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp17>.
    ls_info = info( doc  = doc
                          node = node ).
    lv_pointer = lo_doc->pointer( node ).
    lv_root = lo_doc->pointer( ls_info-resource ).
    result = ls_info-base && `#` && substring( val = lv_pointer off = strlen( lv_root ) ).

  ENDMETHOD.

  METHOD apply.

    DATA temp16 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
    CLEAR temp16.
    temp16-doc = at-doc.
    temp16-node = node.
    temp16-inst = inst.
    temp16-path = path.
    sub = eval( temp16 ).
    IF sub-valid = abap_false.
      eval-valid = abap_false.
      INSERT LINES OF sub-t_error INTO TABLE eval-t_error.
    ENDIF.

  ENDMETHOD.

  METHOD merge.

    " one by one: INSERT LINES OF a name the table has already dumps
    DATA lv_name LIKE LINE OF from-t_prop.
    DATA lv_item LIKE LINE OF from-t_item.
    LOOP AT from-t_prop INTO lv_name.
      INSERT lv_name INTO TABLE eval-t_prop.
    ENDLOOP.
    LOOP AT from-t_item INTO lv_item.
      INSERT lv_item INTO TABLE eval-t_item.
    ENDLOOP.
    IF from-all_items = abap_true.
      eval-all_items = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD name_matches.

    DATA lv_pattern TYPE zabaputil_cl_util_jsch_json=>ty_s_node-member_name.
    FIELD-SYMBOLS <temp19> LIKE LINE OF mt_doc.
    DATA temp20 LIKE sy-tabix.
    FIELD-SYMBOLS <temp1> LIKE LINE OF <temp19>->mt_node.
    DATA temp2 LIKE sy-tabix.
        DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.
    temp20 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp2 = sy-tabix.
    READ TABLE <temp19>->mt_node INDEX pattern ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_pattern = <temp1>-member_name.
    TRY.
        result = zabaputil_cl_util_jsch_regex=>search( pattern = lv_pattern
                                                       text    = name ).
      CATCH zabaputil_cx_util_jsch_error INTO lx_error.
        fail_schema( at      = at
                     id      = pattern
                     message = |the pattern cannot be evaluated: { lx_error->get_text( ) }| ).
    ENDTRY.

  ENDMETHOD.

  METHOD kw_properties.

    DATA lv_matched TYPE abap_bool.
    DATA lv_sub TYPE i.

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp21> LIKE LINE OF mt_doc.
    DATA temp22 LIKE sy-tabix.
    DATA lv_properties TYPE i.
    DATA lv_patterns TYPE i.
    DATA lv_additional TYPE i.
    DATA lv_names TYPE i.
    DATA temp17 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    DATA lv_member LIKE LINE OF temp17.
      DATA lv_name TYPE zabaputil_cl_util_jsch_json=>ty_s_node-member_name.
      FIELD-SYMBOLS <temp23> LIKE LINE OF mo_inst->mt_node.
      DATA temp24 LIKE sy-tabix.
        DATA temp18 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA lv_pattern LIKE LINE OF temp18.
            FIELD-SYMBOLS <temp19> LIKE LINE OF lo_doc->mt_node.
            DATA temp20 LIKE sy-tabix.
        DATA lo_keep LIKE mo_inst.
        DATA lt_keep LIKE mt_active.
        DATA temp21 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
        DATA ls_name TYPE zabaputil_cl_util_jsch_val=>ty_s_eval.
          DATA ls_error LIKE LINE OF ls_name-t_error.
    temp22 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp21>.
    sy-tabix = temp22.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp21>.
    lv_properties = keyword( at   = at
                                   name = `properties` ).
    lv_patterns = keyword( at   = at
                                 name = `patternProperties` ).
    lv_additional = keyword( at   = at
                                   name = `additionalProperties` ).
    lv_names = keyword( at   = at
                              name = `propertyNames` ).
    IF lv_properties = 0 AND lv_patterns = 0 AND lv_additional = 0 AND lv_names = 0.
      RETURN.
    ENDIF.

    temp17 = mo_inst->children( at-inst ).
    LOOP AT temp17 INTO lv_member.
      temp24 = sy-tabix.
      READ TABLE mo_inst->mt_node INDEX lv_member ASSIGNING <temp23>.
      sy-tabix = temp24.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      lv_name = <temp23>-member_name.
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
        temp18 = lo_doc->children( lv_patterns ).
        LOOP AT temp18 INTO lv_pattern.
          IF name_matches( at      = at
                           pattern = lv_pattern
                           name    = lv_name ) = abap_true.
            lv_matched = abap_true.
            INSERT lv_name INTO TABLE eval-t_prop.
            temp20 = sy-tabix.
            READ TABLE lo_doc->mt_node INDEX lv_pattern ASSIGNING <temp19>.
            sy-tabix = temp20.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
            apply( EXPORTING at   = at
                             node = lv_pattern
                             inst = lv_member
                             path = |{ at-path }/patternProperties/{ token( <temp19>-member_name ) }|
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
        lo_keep = mo_inst.
        " the references being followed belong to the values of the document
        lt_keep = mt_active.
        CLEAR mt_active.
        mo_inst = zabaputil_cl_util_jsch_json=>parse( zabaputil_cl_util_jsch_json=>escape( lv_name ) ).
        CLEAR temp21.
        temp21-doc = at-doc.
        temp21-node = lv_names.
        temp21-inst = 1.
        temp21-path = |{ at-path }/propertyNames|.
        ls_name = eval( temp21 ).
        mo_inst = lo_keep.
        mt_active = lt_keep.
        IF ls_name-valid = abap_false.
          eval-valid = abap_false.
          LOOP AT ls_name-t_error INTO ls_error.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp25> LIKE LINE OF mt_doc.
    DATA temp26 LIKE sy-tabix.
    DATA lt_item TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    DATA lv_prefix TYPE i.
    DATA lv_items TYPE i.
    DATA lv_contains TYPE i.
    DATA lt_prefix TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
    DATA lv_item LIKE LINE OF lt_item.
        FIELD-SYMBOLS <temp22> LIKE LINE OF lt_prefix.
        DATA temp23 LIKE sy-tabix.
      DATA temp24 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
    DATA lv_min_id TYPE i.
    DATA lv_max_id TYPE i.
      DATA temp25 TYPE string.
    temp26 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp25>.
    sy-tabix = temp26.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp25>.
    lt_item = mo_inst->children( at-inst ).
    lv_prefix = keyword( at   = at
                               name = `prefixItems` ).
    lv_items = keyword( at   = at
                              name = `items` ).
    lv_contains = keyword( at   = at
                                 name = `contains` ).

    lt_prefix = lo_doc->children( lv_prefix ).
    LOOP AT lt_item INTO lv_item.
      lv_position = sy-tabix - 1.
      IF lv_position < lines( lt_prefix ).
        INSERT lv_position INTO TABLE eval-t_item.
        temp23 = sy-tabix.
        READ TABLE lt_prefix INDEX lv_position + 1 ASSIGNING <temp22>.
        sy-tabix = temp23.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        apply( EXPORTING at   = at
                         node = <temp22>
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
      CLEAR temp24.
      temp24-doc = at-doc.
      temp24-node = lv_contains.
      temp24-inst = lv_item.
      temp24-path = |{ at-path }/contains|.
      ls_item = eval( temp24 ).
      IF ls_item-valid = abap_true.
        lv_count = lv_count + 1.
        INSERT lv_position INTO TABLE eval-t_item.
      ENDIF.
    ENDLOOP.

    lv_min_id = keyword( at   = at
                               name = `minContains` ).
    IF lv_min_id <> 0.
      lv_min = schema_count( at = at
                             id = lv_min_id ).
    ENDIF.
    lv_max_id = keyword( at   = at
                               name = `maxContains` ).
    IF lv_max_id <> 0.
      lv_max = schema_count( at = at
                             id = lv_max_id ).
    ENDIF.

    IF lv_count < lv_min.
      IF lv_min_id <> 0.
        temp25 = `minContains`.
      ELSE.
        temp25 = `contains`.
      ENDIF.
      add_error( EXPORTING at      = at
                           keyword = temp25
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp27> LIKE LINE OF mt_doc.
    DATA temp33 LIKE sy-tabix.
    DATA lv_id TYPE i.
      DATA temp26 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
      DATA lv_sub LIKE LINE OF temp26.
      DATA temp27 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA temp28 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
      DATA temp29 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA lv_index TYPE i.
        DATA temp30 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
          DATA temp31 LIKE LINE OF lt_valid.
      DATA temp32 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
    temp33 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp27>.
    sy-tabix = temp33.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp27>.

    lv_id = keyword( at   = at
                           name = `allOf` ).
    IF lv_id <> 0.
      temp26 = lo_doc->children( lv_id ).
      LOOP AT temp26 INTO lv_sub.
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
      temp27 = lo_doc->children( lv_id ).
      LOOP AT temp27 INTO lv_sub.
        CLEAR temp28.
        temp28-doc = at-doc.
        temp28-node = lv_sub.
        temp28-inst = at-inst.
        temp28-path = |{ at-path }/anyOf/{ sy-tabix - 1 }|.
        ls_sub = eval( temp28 ).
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
      temp29 = lo_doc->children( lv_id ).
      LOOP AT temp29 INTO lv_sub.
        " sy-tabix is taken before the evaluation, which loops itself
        lv_index = sy-tabix - 1.
        CLEAR temp30.
        temp30-doc = at-doc.
        temp30-node = lv_sub.
        temp30-inst = at-inst.
        temp30-path = |{ at-path }/oneOf/{ lv_index }|.
        ls_sub = eval( temp30 ).
        IF ls_sub-valid = abap_true.
          lv_valid = lv_valid + 1.
          ls_one = ls_sub.
          temp31 = |{ lv_index }|.
          INSERT temp31 INTO TABLE lt_valid.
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
      CLEAR temp32.
      temp32-doc = at-doc.
      temp32-node = lv_id.
      temp32-inst = at-inst.
      temp32-path = |{ at-path }/not|.
      ls_sub = eval( temp32 ).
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

    DATA lv_if TYPE i.
    DATA temp33 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
    DATA ls_if TYPE zabaputil_cl_util_jsch_val=>ty_s_eval.
      DATA lv_then TYPE i.
      DATA lv_else TYPE i.
    lv_if = keyword( at   = at
                           name = `if` ).
    IF lv_if = 0.
      RETURN.
    ENDIF.

    " the outcome of if is no error of its own - it picks then or else
    CLEAR temp33.
    temp33-doc = at-doc.
    temp33-node = lv_if.
    temp33-inst = at-inst.
    temp33-path = |{ at-path }/if|.
    ls_if = eval( temp33 ).
    IF ls_if-valid = abap_true.
      merge( EXPORTING from = ls_if
             CHANGING  eval = eval ).
      lv_then = keyword( at   = at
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
      lv_else = keyword( at   = at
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
      FIELD-SYMBOLS <ls_info> TYPE zabaputil_cl_util_jsch_val=>ty_s_info.
      FIELD-SYMBOLS <temp34> LIKE LINE OF mt_doc.
      DATA temp35 LIKE sy-tabix.
      FIELD-SYMBOLS <temp35> LIKE LINE OF <temp34>->mt_node.
      DATA temp36 LIKE sy-tabix.

    lv_node = node.
    WHILE lv_node > 0.
      READ TABLE mt_info WITH KEY doc = doc node = lv_node ASSIGNING <ls_info>.
      IF sy-subrc = 0.
        result = <ls_info>.
        result-node = node.
        RETURN.
      ENDIF.
      temp35 = sy-tabix.
      READ TABLE mt_doc INDEX doc ASSIGNING <temp34>.
      sy-tabix = temp35.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      temp36 = sy-tabix.
      READ TABLE <temp34>->mt_node INDEX lv_node ASSIGNING <temp35>.
      sy-tabix = temp36.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      lv_node = <temp35>-parent.
    ENDWHILE.
    CLEAR result.
    result-doc = doc.
    result-node = node.
    result-resource = 1.

  ENDMETHOD.

  METHOD lookup.

    DATA lv_resource TYPE string.
    DATA lv_fragment TYPE string.
    FIELD-SYMBOLS <ls_resource> TYPE zabaputil_cl_util_jsch_val=>ty_s_resource.
      FIELD-SYMBOLS <temp36> LIKE LINE OF mt_doc.
      DATA temp37 LIKE sy-tabix.
    lv_resource = zabaputil_cl_util_jsch_uri=>without_fragment( uri ).
    lv_fragment = zabaputil_cl_util_jsch_uri=>fragment( uri ).

    READ TABLE mt_resource WITH KEY uri = lv_resource ASSIGNING <ls_resource>.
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
      temp37 = sy-tabix.
      READ TABLE mt_doc INDEX result-doc ASSIGNING <temp36>.
      sy-tabix = temp37.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result-node = <temp36>->resolve( pointer = lv_fragment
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp37> LIKE LINE OF mt_doc.
    DATA temp39 LIKE sy-tabix.
    DATA lv_ref TYPE i.
    DATA lv_uri TYPE string.
    DATA ls_target TYPE zabaputil_cl_util_jsch_val=>ty_s_active.
        DATA temp38 TYPE zabaputil_cl_util_jsch_val=>ty_s_at.
    temp39 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp37>.
    sy-tabix = temp39.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp37>.
    lv_ref = keyword( at   = at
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
    lv_uri = zabaputil_cl_util_jsch_uri=>resolve( base      = info( doc  = at-doc
                                                                           node = at-node )-base
                                                        reference = lo_doc->value( lv_ref ) ).
    ls_target = lookup( at  = at
                              uri = lv_uri ).
    ls_target-inst = at-inst.

    INSERT ls_target INTO TABLE mt_active.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = |The reference { lv_uri } loops without consuming the document|.
    ENDIF.
    TRY.
        CLEAR temp38.
        temp38-doc = ls_target-doc.
        temp38-node = ls_target-node.
        temp38-inst = at-inst.
        temp38-path = |{ at-path }/$ref|.
        ls_sub = eval( temp38 ).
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

    FIELD-SYMBOLS <temp39> LIKE LINE OF mt_doc.
    DATA temp40 LIKE sy-tabix.
    temp40 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp39>.
    sy-tabix = temp40.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    result = <temp39>->member( id          = at-node
                                       member_name = name ).

  ENDMETHOD.

  METHOD fail_schema.

    RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
      EXPORTING
        val = |The schema is wrong at { absolute( doc  = at-doc
                                                  node = id ) }: { message }|.

  ENDMETHOD.

  METHOD schema_number.

    FIELD-SYMBOLS <temp41> LIKE LINE OF mt_doc.
    DATA temp42 LIKE sy-tabix.
    FIELD-SYMBOLS <temp43> LIKE LINE OF mt_doc.
    DATA temp44 LIKE sy-tabix.
    temp42 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp41>.
    sy-tabix = temp42.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    IF <temp41>->kind( id ) <> zabaputil_cl_util_jsch_json=>c_kind-number.
      fail_schema( at      = at
                   id      = id
                   message = `a number is expected` ).
    ENDIF.
    temp44 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp43>.
    sy-tabix = temp44.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    result = zabaputil_cl_util_jsch_num=>normalize( <temp43>->value( id ) ).

  ENDMETHOD.

  METHOD schema_count.

    DATA ls_num TYPE zabaputil_cl_util_jsch_num=>ty_s_num.
    ls_num = schema_number( at = at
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
        DATA temp45 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA lv_child LIKE LINE OF temp45.
          FIELD-SYMBOLS <temp46> LIKE LINE OF doc->mt_node.
          DATA temp47 LIKE sy-tabix.
          DATA temp40 LIKE LINE OF lt_member.
        DATA temp48 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.

    CASE doc->kind( id ).
      WHEN zabaputil_cl_util_jsch_json=>c_kind-object.
        temp45 = doc->children( id ).
        LOOP AT temp45 INTO lv_child.
          temp47 = sy-tabix.
          READ TABLE doc->mt_node INDEX lv_child ASSIGNING <temp46>.
          sy-tabix = temp47.
          IF sy-subrc <> 0.
            ASSERT 1 = 0.
          ENDIF.
          temp40 = zabaputil_cl_util_jsch_json=>escape( <temp46>-member_name ) && `:`
&& canonical( doc = doc
id = lv_child ).
          INSERT temp40 INTO TABLE lt_member.
        ENDLOOP.
        SORT lt_member.
        result = `{` && concat_lines_of( table = lt_member sep = `,` ) && `}`.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-array.
        temp48 = doc->children( id ).
        LOOP AT temp48 INTO lv_child.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp41> LIKE LINE OF mt_doc.
    DATA temp42 LIKE sy-tabix.
    DATA lv_type TYPE i.
        DATA temp49 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
        DATA lv_item LIKE LINE OF temp49.
    DATA lv_kind TYPE string.
    DATA lv_name LIKE LINE OF lt_type.
    temp42 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp41>.
    sy-tabix = temp42.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp41>.
    lv_type = keyword( at   = at
                             name = `type` ).
    IF lv_type = 0.
      RETURN.
    ENDIF.

    CASE lo_doc->kind( lv_type ).
      WHEN zabaputil_cl_util_jsch_json=>c_kind-string.
        INSERT lo_doc->value( lv_type ) INTO TABLE lt_type.
      WHEN zabaputil_cl_util_jsch_json=>c_kind-array.
        temp49 = lo_doc->children( lv_type ).
        LOOP AT temp49 INTO lv_item.
          INSERT lo_doc->value( lv_item ) INTO TABLE lt_type.
        ENDLOOP.
      WHEN OTHERS.
        fail_schema( at      = at
                     id      = lv_type
                     message = `type is a string or an array of strings` ).
    ENDCASE.

    lv_kind = mo_inst->kind( at-inst ).
    LOOP AT lt_type INTO lv_name.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp43> LIKE LINE OF mt_doc.
    DATA temp44 LIKE sy-tabix.
    DATA lv_const TYPE i.
    DATA lv_enum TYPE i.
      DATA temp50 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
      DATA lv_item LIKE LINE OF temp50.
    temp44 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp43>.
    sy-tabix = temp44.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp43>.
    lv_const = keyword( at   = at
                              name = `const` ).
    lv_enum = keyword( at   = at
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
      temp50 = lo_doc->children( lv_enum ).
      LOOP AT temp50 INTO lv_item.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp45> LIKE LINE OF mt_doc.
    DATA temp46 LIKE sy-tabix.
    DATA ls_value TYPE zabaputil_cl_util_jsch_num=>ty_s_num.
    DATA lv_text TYPE string.
      DATA ls_divisor TYPE zabaputil_cl_util_jsch_num=>ty_s_num.
    temp46 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp45>.
    sy-tabix = temp46.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp45>.
    ls_value = zabaputil_cl_util_jsch_num=>normalize( mo_inst->value( at-inst ) ).
    lv_text = mo_inst->value( at-inst ).

    lv_id = keyword( at   = at
                     name = `multipleOf` ).
    IF lv_id <> 0.
      ls_divisor = schema_number( at = at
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp47> LIKE LINE OF mt_doc.
    DATA temp48 LIKE sy-tabix.
    DATA lv_value TYPE string.
      DATA lv_length TYPE i.
          DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.
    temp48 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp47>.
    sy-tabix = temp48.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp47>.
    lv_value = mo_inst->value( at-inst ).

    lv_id = keyword( at   = at
                     name = `maxLength` ).
    IF lv_id <> 0.
      lv_length = code_points( lv_value ).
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
        CATCH zabaputil_cx_util_jsch_error INTO lx_error.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp49> LIKE LINE OF mt_doc.
    DATA temp50 LIKE sy-tabix.
    DATA lt_item TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
      DATA lv_item LIKE LINE OF lt_item.
    temp50 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp49>.
    sy-tabix = temp50.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp49>.
    lt_item = mo_inst->children( at-inst ).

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
      LOOP AT lt_item INTO lv_item.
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

    DATA lo_doc LIKE LINE OF mt_doc.
    FIELD-SYMBOLS <temp51> LIKE LINE OF mt_doc.
    DATA temp52 LIKE sy-tabix.
    DATA lv_count TYPE i.
      DATA temp51 TYPE zabaputil_cl_util_jsch_json=>ty_t_id.
      DATA lv_name LIKE LINE OF temp51.
    temp52 = sy-tabix.
    READ TABLE mt_doc INDEX at-doc ASSIGNING <temp51>.
    sy-tabix = temp52.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lo_doc = <temp51>.
    lv_count = lines( mo_inst->children( at-inst ) ).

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
      temp51 = lo_doc->children( lv_id ).
      LOOP AT temp51 INTO lv_name.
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
