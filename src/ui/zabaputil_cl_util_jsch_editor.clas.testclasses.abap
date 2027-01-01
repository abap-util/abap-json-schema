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

    mo_test = z2ui5_cl_frontend_sim=>start_instance( NEW zabaputil_cl_util_jsch_editor( ) ).

  ENDMETHOD.

  METHOD app.

    " the instance of the last roundtrip - an older one is a dead copy
    result = CAST #( mo_test->get_app_instance( ) ).

  ENDMETHOD.

  METHOD data_url.

    result = `data:application/json;base64,` &&
             zabaputil_cl_util_jsch_context=>conv_encode_x_base64(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_string( text ) ).

  ENDMETHOD.

  METHOD downloaded.

    " the response is read as text: the table types of the simulator have no
    " form the 7.02 lint of this repository can read
    DATA(lv_response) = mo_test->get_response_json( ).
    DATA(lv_prefix) = |data:{ mime_type };base64,|.

    cl_abap_unit_assert=>assert_true( xsdbool( lv_response CS z2ui5_if_client=>cs_event-download_b64_file
                                           AND lv_response CS lv_prefix
                                           AND lv_response CS |"{ file_name }"| ) ).
    DATA(lv_uri) = lv_prefix && substring_before( val = substring_after( val = lv_response
                                                                         sub = lv_prefix )
                                                  sub = `"` ).
    result = zabaputil_cl_util_jsch_context=>conv_get_string_by_xstring(
                 zabaputil_cl_util_jsch_context=>conv_get_xstring_by_data_uri( lv_uri ) ).

  ENDMETHOD.

  METHOD starts_with_the_example.

    DATA(lo_app) = app( ).

    " the quantity of the example is below the minimum
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_error ) ).
    cl_abap_unit_assert=>assert_equals( exp = `minimum`
                                        act = lo_app->t_error[ 1 ]-keyword ).
    cl_abap_unit_assert=>assert_equals( exp = `/quantity`
                                        act = lo_app->t_error[ 1 ]-instance_location ).
    cl_abap_unit_assert=>assert_equals( exp = `/properties/quantity/minimum`
                                        act = lo_app->t_error[ 1 ]-keyword_location ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_app->status CS `1 validation findings` ) ).
    DATA(lv_view) = mo_test->get_view( z2ui5_if_client=>cs_view-main ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_view CS `JSON Schema Editor`
                                           AND lv_view CS `Validation findings` ) ).

  ENDMETHOD.

  METHOD validates_a_changed_document.

    " the user types a quantity the schema allows
    mo_test->set_value( name  = `DOCUMENT`
                        value = `{"order":"4500004711","quantity":2}` )->click( `VALIDATE` ).

    DATA(lo_app) = app( ).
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
    cl_abap_unit_assert=>assert_true( xsdbool( lo_app->status CS `2 validation findings` ) ).

  ENDMETHOD.

  METHOD uses_the_valid_example.

    mo_test->click( `DOCUMENT_VALID` ).

    DATA(lo_app) = app( ).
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

    mo_test->set_value( name  = `UPLOAD`
                        value = data_url( `{"type":"array"}` ) ).
    mo_test->set_value( name  = `UPLOAD_NAME`
                        value = `list.schema.json` )->click( `SCHEMA_LOAD` ).

    DATA(lo_app) = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"array"}`
                                        act = lo_app->schema ).
    " the document of the example is an object
    cl_abap_unit_assert=>assert_equals( exp = `type`
                                        act = lo_app->t_error[ 1 ]-keyword ).
    " the uploader is empty for the next file
    cl_abap_unit_assert=>assert_initial( lo_app->upload ).
    cl_abap_unit_assert=>assert_initial( lo_app->upload_name ).

  ENDMETHOD.

  METHOD loads_a_document_file.

    " UTF-8 beyond ASCII comes through
    mo_test->set_value( name  = `UPLOAD`
                        value = data_url( `{"order":"Bestellung für Köln","quantity":3}` ) )->click( `DOCUMENT_LOAD` ).

    DATA(lo_app) = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"Bestellung für Köln","quantity":3}`
                                        act = lo_app->document ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->status_type ).

  ENDMETHOD.

  METHOD refuses_a_large_file.

    " on the method itself: a roundtrip of the simulator does not carry a
    " model of this size under the transpiler
    DATA(lo_app) = NEW zabaputil_cl_util_jsch_editor( ).
    lo_app->upload = repeat( val = `A`
                             occ = zabaputil_cl_util_jsch_editor=>cv_upload_max + 1 ).

    TRY.
        lo_app->file_text( ).
        cl_abap_unit_assert=>fail( `a file above the limit was read` ).
      CATCH zabaputil_cx_util_jsch_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( exp = `Choose a file smaller than 10 MB.`
                                            act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD refuses_an_empty_file.

    " an empty file is no JSON document: an error, and the uploader is
    " empty again
    mo_test->set_value( name  = `UPLOAD`
                        value = `data:application/json;base64,` )->click( `DOCUMENT_LOAD` ).

    DATA(lo_app) = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_initial( lo_app->upload ).

  ENDMETHOD.

  METHOD refuses_bytes_that_are_no_text.

    " 0xFF 0xFE 0xFD is no UTF-8
    mo_test->set_value( name  = `UPLOAD`
                        value = `data:application/octet-stream;base64,//79` )->click( `SCHEMA_LOAD` ).

    DATA(lo_app) = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lo_app->status_type ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_app->schema CS `"$schema"` ) ).

  ENDMETHOD.

  METHOD says_what_is_no_json.

    mo_test->set_value( name  = `DOCUMENT`
                        value = `[` )->click( `VALIDATE` ).

    DATA(lo_app) = app( ).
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

    mo_test->set_value( name  = `DOCUMENT`
                        value = `{"order":` )->click( `DOCUMENT_SAVE` ).

    DATA(lv_response) = mo_test->get_response_json( ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_response CS z2ui5_if_client=>cs_event-download_b64_file ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = app( )->status_type ).

  ENDMETHOD.

  METHOD example_again.

    mo_test->set_value( name  = `DOCUMENT`
                        value = `{}` ).
    mo_test->set_value( name  = `SCHEMA`
                        value = `{}` )->click( `VALIDATE` ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = app( )->status_type ).

    mo_test->click( `EXAMPLE` ).

    DATA(lo_app) = app( ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500004711","quantity":0}`
                                        act = lo_app->document ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lo_app->status_type ).

  ENDMETHOD.

ENDCLASS.
