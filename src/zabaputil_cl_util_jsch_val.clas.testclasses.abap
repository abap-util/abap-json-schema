CLASS ltcl_val DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS resources FOR TESTING.
    METHODS resources_not_in_enum FOR TESTING.

ENDCLASS.


CLASS ltcl_val IMPLEMENTATION.

  METHOD resources.

    " one statement per line: the downport writes the operands of && on
    " one line, longer than the 255 characters 7.02 takes
    DATA(lv_schema) = `{"$id":"https://example.com/schemas/customer.json",`.
    lv_schema = lv_schema && ` "$defs":{"address":{"$id":"address.json",`.
    lv_schema = lv_schema && `                     "properties":{"city":{"$id":"/city.json"}}},`.
    lv_schema = lv_schema && `          "tag":{"$id":"urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed"}}}`.
    DATA(lo_val) = NEW zabaputil_cl_util_jsch_val( zabaputil_cl_util_jsch_json=>parse( lv_schema ) ).

    DATA(lt_resource) = lo_val->resources( ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_resource ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_resource[ uri = `https://example.com/schemas/customer.json` ]-node ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `https://example.com/schemas/address.json` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `https://example.com/city.json` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_resource[ uri = `urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed` ] ) ) ).

  ENDMETHOD.

  METHOD resources_not_in_enum.

    " a $id inside enum, const or an unknown keyword is data, no identifier
    DATA(lo_val) = NEW zabaputil_cl_util_jsch_val( zabaputil_cl_util_jsch_json=>parse(
      `{"enum":[{"$id":"https://example.com/a.json"}],"x-acme":{"$id":"https://example.com/b.json"}}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_val->resources( ) ) ).

  ENDMETHOD.

ENDCLASS.
