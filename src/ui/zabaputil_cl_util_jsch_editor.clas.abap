"! The JSON Schema Editor - an abap2UI5 app. A schema and a JSON document
"! side by side, each typed or loaded from a file; the validator of this
"! repository says which values of the document fail, with the keyword and
"! both locations. Either input is downloaded as a file.
"!
"! Nothing is stored: the texts live in the app session.
CLASS zabaputil_cl_util_jsch_editor DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_app.

    " bound to the view - nothing else is public

    "! the schema, as typed or loaded
    DATA schema TYPE string.
    "! the JSON document to validate, as typed or loaded
    DATA document TYPE string.
    "! what the last validation said, in one sentence
    DATA status TYPE string.
    "! the type of the message strip: Success, Warning or Error
    DATA status_type TYPE string.
    "! the findings of the last validation
    DATA t_error TYPE zabaputil_cl_util_jsch_result=>ty_t_error.
    "! the file chosen, as a data URL - emptied once it is read
    DATA upload TYPE string.
    "! the name of the file chosen
    DATA upload_name TYPE string.

  PROTECTED SECTION.

    CONSTANTS:
      BEGIN OF cs_event,
        example        TYPE string VALUE `EXAMPLE`,
        schema_load    TYPE string VALUE `SCHEMA_LOAD`,
        schema_save    TYPE string VALUE `SCHEMA_SAVE`,
        document_load  TYPE string VALUE `DOCUMENT_LOAD`,
        document_save  TYPE string VALUE `DOCUMENT_SAVE`,
        document_valid TYPE string VALUE `DOCUMENT_VALID`,
        validate       TYPE string VALUE `VALIDATE`,
      END OF cs_event.

    "! the longest data URL taken as a file: base64 of about 10 MB
    CONSTANTS cv_upload_max TYPE i VALUE 14000000.

    DATA client TYPE REF TO z2ui5_if_client.

    METHODS view_display.

    METHODS on_event.

    "! the example: an order with a quantity below the minimum of its schema
    METHODS example.

    "! validates the document against the schema and fills status and
    "! findings; a schema or a document that cannot be read raises
    "! zabaputil_cx_util_jsch_error
    METHODS validate.

    "! the file chosen as text (UTF-8); a file above the limit raises
    "! zabaputil_cx_util_jsch_error
    METHODS file_text
      RETURNING
        VALUE(result) TYPE string.

    "! hands a text to the browser as a file
    METHODS download
      IMPORTING
        text      TYPE string
        mime_type TYPE string
        file_name TYPE string.

  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_util_jsch_editor IMPLEMENTATION.

  METHOD z2ui5_if_app~main.
          DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.

    me->client = client.
    IF client->check_on_init( ) IS NOT INITIAL.
      example( ).
      TRY.
          validate( ).
        CATCH zabaputil_cx_util_jsch_error INTO lx_error.
          status_type = `Error`.
          status      = lx_error->get_text( ).
      ENDTRY.
      view_display( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      view_display( ).
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_event.
        DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.

    TRY.
        CASE client->get_event( ).
          WHEN cs_event-example.
            example( ).
            validate( ).
          WHEN cs_event-schema_load.
            schema = file_text( ).
            validate( ).
          WHEN cs_event-document_load.
            document = file_text( ).
            validate( ).
          WHEN cs_event-document_valid.
            document = `{"order":"4500004711","quantity":5}`.
            validate( ).
          WHEN cs_event-validate.
            validate( ).
          WHEN cs_event-schema_save.
            " a download is of an input the validator can read
            validate( ).
            download( text      = schema
                      mime_type = `application/schema+json`
                      file_name = `schema.json` ).
          WHEN cs_event-document_save.
            validate( ).
            download( text      = document
                      mime_type = `application/json`
                      file_name = `instance.json` ).
        ENDCASE.
      CATCH zabaputil_cx_util_jsch_error INTO lx_error.
        status_type = `Error`.
        status      = lx_error->get_text( ).
        CLEAR t_error.
    ENDTRY.

    " the uploader is empty again for the next file
    CLEAR: upload, upload_name.

  ENDMETHOD.

  METHOD example.

    schema = `{` && |\n| &&
             `  "$schema": "https://json-schema.org/draft/2020-12/schema",` && |\n| &&
             `  "type": "object",` && |\n| &&
             `  "required": ["order", "quantity"],` && |\n| &&
             `  "properties": {` && |\n|.
    schema = schema &&
             `    "order": {"type": "string", "minLength": 1},` && |\n| &&
             `    "quantity": {"type": "integer", "minimum": 1}` && |\n| &&
             `  }` && |\n| &&
             `}`.
    document = `{"order":"4500004711","quantity":0}`.

  ENDMETHOD.

  METHOD validate.
    DATA lo_result TYPE REF TO zabaputil_cl_util_jsch_result.

    CLEAR t_error.
    lo_result = zabaputil_cl_util_jsch=>create( schema )->validate( document ).
    t_error = lo_result->errors( ).

    IF lo_result->is_valid( ) = abap_true.
      status_type = `Success`.
      status      = `The instance matches the schema.`.
    ELSE.
      status_type = `Warning`.
      status      = |{ lines( t_error ) } validation findings. See the instance and schema paths below.|.
    ENDIF.

  ENDMETHOD.

  METHOD file_text.

    IF strlen( upload ) > cv_upload_max.
      RAISE EXCEPTION TYPE zabaputil_cx_util_jsch_error
        EXPORTING
          val = `Choose a file smaller than 10 MB.`.
    ENDIF.
    result = zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_data_uri( upload ) ).

  ENDMETHOD.

  METHOD download.

    DATA lv_base64 TYPE string.
    DATA temp11 TYPE string_table.
    DATA temp1 LIKE LINE OF temp11.
    lv_base64 = zabaputil_cl_util_jsch_context=>conv_encode_x_base64(
                          zabaputil_cl_util_jsch_context=>conv_get_xstring_by_string( text ) ).

    CLEAR temp11.
    temp1 = |data:{ mime_type };base64,{ lv_base64 }|.
    INSERT temp1 INTO TABLE temp11.
    INSERT file_name INTO TABLE temp11.
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-download_b64_file
                              t_arg = temp11 ).

  ENDMETHOD.

  METHOD view_display.

    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA bar TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA body TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA grid TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA left TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA right TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA table TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA columns TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA cells TYPE REF TO z2ui5_cl_ui5_view_builder.
    view = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:l`      v = `sap.ui.layout`
            )->a( n = `xmlns:z2ui5`  v = `z2ui5.cc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    page = view->ele( `Page`
        )->a( n = `title`          v = `JSON Schema Editor`
        )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    bar = page->ele( `subHeader`
        )->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Example`
        )->a( n = `icon`  v = `sap-icon://education`
        )->a( n = `press` v = client->_event( cs_event-example ) ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Save schema`
        )->a( n = `icon`  v = `sap-icon://download`
        )->a( n = `press` v = client->_event( cs_event-schema_save ) ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Save instance`
        )->a( n = `icon`  v = `sap-icon://download`
        )->a( n = `press` v = client->_event( cs_event-document_save ) ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Validate`
        )->a( n = `icon`  v = `sap-icon://refresh`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( cs_event-validate ) ).

    body = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).

    body->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( status )
        )->a( n = `type`     v = client->_bind( status_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    grid = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan`    v = `XL6 L6 M12 S12`
        )->a( n = `hSpacing`       v = `1`
        )->a( n = `vSpacing`       v = `1`
        )->a( n = `containerQuery` v = `true` ).

    left = grid->ele( `Panel`
        )->a( n = `headerText` v = `Schema / Draft 2020-12` ).
    left->tag( n = `FileUploader` ns = `z2ui5`
        )->a( n = `value`             v = client->_bind( upload )
        )->a( n = `path`              v = client->_bind( upload_name )
        )->a( n = `buttonText`        v = `Load schema`
        )->a( n = `buttonOnly`        v = `true`
        )->a( n = `fileType`          v = `json`
        )->a( n = `checkDirectUpload` v = `true`
        )->a( n = `upload`            v = client->_event( cs_event-schema_load ) ).
    left->tag( `Label`
        )->a( n = `text`     v = `Schema definition`
        )->a( n = `labelFor` v = `schema`
        )->a( n = `width`    v = `100%`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    left->tag( `TextArea`
        )->a( n = `id`    v = `schema`
        )->a( n = `value` v = client->_bind( schema )
        )->a( n = `width` v = `100%`
        )->a( n = `rows`  v = `16` ).

    right = grid->ele( `Panel`
        )->a( n = `headerText` v = `JSON instance` ).
    right->tag( n = `FileUploader` ns = `z2ui5`
        )->a( n = `value`             v = client->_bind( upload )
        )->a( n = `path`              v = client->_bind( upload_name )
        )->a( n = `buttonText`        v = `Load instance`
        )->a( n = `buttonOnly`        v = `true`
        )->a( n = `fileType`          v = `json`
        )->a( n = `checkDirectUpload` v = `true`
        )->a( n = `upload`            v = client->_event( cs_event-document_load ) ).
    right->tag( `Label`
        )->a( n = `text`     v = `Document to validate`
        )->a( n = `labelFor` v = `document`
        )->a( n = `width`    v = `100%`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    right->tag( `TextArea`
        )->a( n = `id`    v = `document`
        )->a( n = `value` v = client->_bind( document )
        )->a( n = `width` v = `100%`
        )->a( n = `rows`  v = `12` ).
    right->tag( `Button`
        )->a( n = `text`  v = `Use valid example instance`
        )->a( n = `press` v = client->_event( cs_event-document_valid ) ).

    body->tag( `Title`
        )->a( n = `text`  v = `Validation findings`
        )->a( n = `level` v = `H3`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    table = body->ele( `Table`
        )->a( n = `items`            v = client->_bind( t_error )
        )->a( n = `noDataText`       v = `No findings`
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `30` ).

    columns = table->ele( `columns` ).
    columns->ele( `Column`
        )->tag( `Text`
            )->a( n = `text` v = `Message` ).
    columns->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin`    v = `true`
        )->tag( `Text`
            )->a( n = `text` v = `Instance` ).
    columns->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin`    v = `true`
        )->tag( `Text`
            )->a( n = `text` v = `Keyword` ).
    columns->ele( `Column`
        )->a( n = `minScreenWidth` v = `Tablet`
        )->a( n = `demandPopin`    v = `true`
        )->tag( `Text`
            )->a( n = `text` v = `Schema path` ).

    cells = table->ele( `items`
        )->ele( `ColumnListItem`
            )->ele( `cells` ).
    cells->tag( `Text`
        )->a( n = `text` v = `{MESSAGE}` ).
    cells->tag( `Text`
        )->a( n = `text` v = `{INSTANCE_LOCATION}` ).
    cells->tag( `Text`
        )->a( n = `text` v = `{KEYWORD}` ).
    cells->tag( `Text`
        )->a( n = `text` v = `{KEYWORD_LOCATION}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
