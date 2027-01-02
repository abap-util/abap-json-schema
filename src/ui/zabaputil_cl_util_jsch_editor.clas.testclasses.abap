CLASS ltcl_editor DEFINITION DEFERRED.
CLASS zabaputil_cl_util_jsch_editor DEFINITION LOCAL FRIENDS ltcl_editor.

" The editor driven through the framework by z2ui5_cl_frontend_sim of
" abap2UI5/headless-frontend. Every roundtrip of the simulator saves the app
" as a draft in the framework's draft table, hence the risk level.
CLASS ltcl_editor DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_test TYPE REF TO z2ui5_cl_frontend_sim.

    METHODS setup.

    METHODS app
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_jsch_editor.

    "! a text as the data URL the uploader hands over
    METHODS data_url
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the text the last roundtrip sent the browser to download under the
    "! file name - fails when it sent none
    METHODS downloaded
      IMPORTING
        file_name     TYPE string
        mime_type     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS starts_with_the_example FOR TESTING.
    METHODS validates_a_changed_document FOR TESTING.
    METHODS uses_the_valid_example FOR TESTING.
    METHODS validates_a_changed_schema FOR TESTING.
    METHODS loads_a_schema_file FOR TESTING.
    METHODS loads_a_document_file FOR TESTING.
    METHODS refuses_a_large_file FOR TESTING.
    METHODS refuses_an_empty_file FOR TESTING.
    METHODS refuses_bytes_that_are_no_text FOR TESTING.
    METHODS says_what_is_no_json FOR TESTING.
    METHODS saves_the_schema FOR TESTING.
    METHODS saves_the_document FOR TESTING.
    METHODS saves_nothing_it_cannot_read FOR TESTING.
    METHODS example_again FOR TESTING.

ENDCLASS.


CLASS ltcl_editor IMPLEMENTATION.

  METHOD setup.

    DATA temp1 TYPE REF TO zabaputil_cl_util_jsch_editor.
    CREATE OBJECT temp1 TYPE zabaputil_cl_util_jsch_editor.
    mo_test = z2ui5_cl_frontend_sim=>start_instance( temp1 ).

  ENDMETHOD.

  METHOD app.

    " the instance of the last roundtrip - an older one is a dead copy
    DATA temp2 TYPE REF TO zabaputil_cl_util_jsch_editor.
    temp2 ?= mo_test->get_app_instance( ).
    result = temp2.

  ENDMETHOD.

  METHOD data_url.

    result = `data:application/json;base64,` &&
             zabaputil_cl_util_jsch_context=>conv_encode_x_base64(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_string( text ) ).

  ENDMETHOD.

  METHOD downloaded.

    " the response is read as text: the table types of the simulator have no
    " form the 7.02 lint of this repository can read
    DATA lv_response TYPE string.
    DATA lv_prefix TYPE string.
    DATA temp1 TYPE xsdboolean.
    DATA lv_uri TYPE string.
    lv_response = mo_test->get_response_json( ).
    lv_prefix = |data:{ mime_type };base64,|.

    temp1 = boolc( lv_response CS z2ui5_if_client=>cs_event-download_b64_file
AND lv_response CS lv_prefix
AND lv_response CS |"{ file_name }"| ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    lv_uri = lv_prefix && substring_before( val = substring_after( val = lv_response
                                                                         sub = lv_prefix )
                                                  sub = `"` ).
    result = zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_data_uri( lv_uri ) ).

  ENDMETHOD.

  METHOD starts_with_the_example.

    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lo_app->t_error.
    DATA temp4 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lo_app->t_error.
    DATA temp6 LIKE sy-tabix.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lo_app->t_error.
    DATA temp8 LIKE sy-tabix.
    DATA temp2 TYPE xsdboolean.
    DATA lv_view TYPE string.
    DATA temp3 TYPE xsdboolean.
    lo_app = app( ).

    " the quantity of the example is below the minimum
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_error ) ).
    temp4 = sy-tabix.
    READ TABLE lo_app->t_error INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `minimum`
                                        act = <temp3>-keyword ).
    temp6 = sy-tabix.
    READ TABLE lo_app->t_error INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `/quantity`
                                        act = <temp5>-instance_location ).
    temp8 = sy-tabix.
    READ TABLE lo_app->t_error INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `/properties/quantity/minimum`
                                        act = <temp7>-keyword_location ).
    temp2 = boolc( lo_app->status CS `1 validation findings` ).
    cl_abap_unit_assert=>assert_true( temp2 ).
    lv_view = mo_test->get_view( z2ui5_if_client=>cs_view-main ).
    temp3 = boolc( lv_view CS `JSON Schema Editor`
AND lv_view CS `Validation findings` ).
    cl_abap_unit_assert=>assert_true( temp3 ).

  ENDMETHOD.

  METHOD validates_a_changed_document.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.
    DATA temp4 TYPE xsdboolean.

    " the user types a quantity the schema allows
    mo_test->set_value( name  = `DOCUMENT`
                        value = `{"order":"4500004711","quantity":2}` )->click( `VALIDATE` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_equals( exp = `The instance matches the schema.`
                                        act = lo_app->status ).
    cl_abap_unit_assert=>assert_initial( lo_app->t_error ).

    " and one that misses a required member as well
    mo_test->set_value( name  = `DOCUMENT`
                        value = `{"quantity":0}` )->click( `VALIDATE` ).
    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_app->t_error ) ).
    temp4 = boolc( lo_app->status CS `2 validation findings` ).
    cl_abap_unit_assert=>assert_true( temp4 ).

  ENDMETHOD.

  METHOD uses_the_valid_example.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.

    mo_test->click( `DOCUMENT_VALID` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500004711","quantity":5}`
                                        act = lo_app->document ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->status_type ).

  ENDMETHOD.

  METHOD validates_a_changed_schema.

    mo_test->set_value( name  = `SCHEMA`
                        value = `{"type":"object","properties":{"quantity":{"minimum":0}}}` )->click( `VALIDATE` ).

    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = app( )->status_type ).

  ENDMETHOD.

  METHOD loads_a_schema_file.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.
    FIELD-SYMBOLS <temp9> LIKE LINE OF lo_app->t_error.
    DATA temp10 LIKE sy-tabix.

    mo_test->set_value( name  = `UPLOAD`
                        value = data_url( `{"type":"array"}` ) ).
    mo_test->set_value( name  = `UPLOAD_NAME`
                        value = `list.schema.json` )->click( `SCHEMA_LOAD` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"array"}`
                                        act = lo_app->schema ).
    " the document of the example is an object
    temp10 = sy-tabix.
    READ TABLE lo_app->t_error INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `type`
                                        act = <temp9>-keyword ).
    " the uploader is empty for the next file
    cl_abap_unit_assert=>assert_initial( lo_app->upload ).
    cl_abap_unit_assert=>assert_initial( lo_app->upload_name ).

  ENDMETHOD.

  METHOD loads_a_document_file.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.

    " UTF-8 beyond ASCII comes through
    mo_test->set_value( name  = `UPLOAD`
                        value = data_url( `{"order":"Bestellung für Köln","quantity":3}` ) )->click( `DOCUMENT_LOAD` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"Bestellung für Köln","quantity":3}`
                                        act = lo_app->document ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->status_type ).

  ENDMETHOD.

  METHOD refuses_a_large_file.

    " on the method itself: a roundtrip of the simulator does not carry a
    " model of this size under the transpiler
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.
        DATA lx_error TYPE REF TO zabaputil_cx_util_jsch_error.
    CREATE OBJECT lo_app TYPE zabaputil_cl_util_jsch_editor.
    lo_app->upload = repeat( val = `A`
                             occ = zabaputil_cl_util_jsch_editor=>cv_upload_max + 1 ).

    TRY.
        lo_app->file_text( ).
        cl_abap_unit_assert=>fail( `a file above the limit was read` ).
      CATCH zabaputil_cx_util_jsch_error INTO lx_error.
        cl_abap_unit_assert=>assert_equals( exp = `Choose a file smaller than 10 MB.`
                                            act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD refuses_an_empty_file.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.

    " an empty file is no JSON document: an error, and the uploader is
    " empty again
    mo_test->set_value( name  = `UPLOAD`
                        value = `data:application/json;base64,` )->click( `DOCUMENT_LOAD` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_initial( lo_app->upload ).

  ENDMETHOD.

  METHOD refuses_bytes_that_are_no_text.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.
    DATA temp5 TYPE xsdboolean.

    " 0xFF 0xFE 0xFD is no UTF-8
    mo_test->set_value( name  = `UPLOAD`
                        value = `data:application/octet-stream;base64,//79` )->click( `SCHEMA_LOAD` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lo_app->status_type ).
    temp5 = boolc( lo_app->schema CS `"$schema"` ).
    cl_abap_unit_assert=>assert_true( temp5 ).

  ENDMETHOD.

  METHOD says_what_is_no_json.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.

    mo_test->set_value( name  = `DOCUMENT`
                        value = `[` )->click( `VALIDATE` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_not_initial( lo_app->status ).
    cl_abap_unit_assert=>assert_initial( lo_app->t_error ).

  ENDMETHOD.

  METHOD saves_the_schema.

    mo_test->set_value( name  = `SCHEMA`
                        value = `{"type":"object"}` )->click( `SCHEMA_SAVE` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"type":"object"}`
                                        act = downloaded( file_name = `schema.json`
                                                          mime_type = `application/schema+json` ) ).

  ENDMETHOD.

  METHOD saves_the_document.

    " a document with findings is saved as well: it is what was typed
    mo_test->click( `DOCUMENT_SAVE` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500004711","quantity":0}`
                                        act = downloaded( file_name = `instance.json`
                                                          mime_type = `application/json` ) ).

  ENDMETHOD.

  METHOD saves_nothing_it_cannot_read.
    DATA lv_response TYPE string.
    DATA temp6 TYPE xsdboolean.

    mo_test->set_value( name  = `DOCUMENT`
                        value = `{"order":` )->click( `DOCUMENT_SAVE` ).

    lv_response = mo_test->get_response_json( ).
    temp6 = boolc( lv_response CS z2ui5_if_client=>cs_event-download_b64_file ).
    cl_abap_unit_assert=>assert_false( temp6 ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = app( )->status_type ).

  ENDMETHOD.

  METHOD example_again.
    DATA lo_app TYPE REF TO zabaputil_cl_util_jsch_editor.

    mo_test->set_value( name  = `DOCUMENT`
                        value = `{}` ).
    mo_test->set_value( name  = `SCHEMA`
                        value = `{}` )->click( `VALIDATE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = app( )->status_type ).

    mo_test->click( `EXAMPLE` ).

    lo_app = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500004711","quantity":0}`
                                        act = lo_app->document ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lo_app->status_type ).

  ENDMETHOD.

ENDCLASS.
