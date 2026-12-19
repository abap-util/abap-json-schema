CLASS ltcl_uri DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS rfc_normal FOR TESTING.
    METHODS rfc_abnormal FOR TESTING.
    METHODS urn FOR TESTING.
    METHODS fragment FOR TESTING.
    METHODS percent_decode FOR TESTING.
    METHODS parse FOR TESTING.

    METHODS assert_resolves
      IMPORTING
        reference TYPE string
        target    TYPE string.

ENDCLASS.


CLASS ltcl_uri IMPLEMENTATION.

  METHOD assert_resolves.

    cl_abap_unit_assert=>assert_equals( exp = target
                                        act = zabaputil_cl_util_jsch_uri=>resolve( base      = `http://a/b/c/d;p?q`
                                                                                   reference = reference )
                                        msg = reference ).

  ENDMETHOD.

  METHOD rfc_normal.

    " RFC 3986, section 5.4.1
    assert_resolves( reference = `g:h`           target = `g:h` ).
    assert_resolves( reference = `g`             target = `http://a/b/c/g` ).
    assert_resolves( reference = `./g`           target = `http://a/b/c/g` ).
    assert_resolves( reference = `g/`            target = `http://a/b/c/g/` ).
    assert_resolves( reference = `/g`            target = `http://a/g` ).
    assert_resolves( reference = `//g`           target = `http://g` ).
    assert_resolves( reference = `?y`            target = `http://a/b/c/d;p?y` ).
    assert_resolves( reference = `g?y`           target = `http://a/b/c/g?y` ).
    assert_resolves( reference = `#s`            target = `http://a/b/c/d;p?q#s` ).
    assert_resolves( reference = `g#s`           target = `http://a/b/c/g#s` ).
    assert_resolves( reference = `g?y#s`         target = `http://a/b/c/g?y#s` ).
    assert_resolves( reference = `;x`            target = `http://a/b/c/;x` ).
    assert_resolves( reference = `g;x`           target = `http://a/b/c/g;x` ).
    assert_resolves( reference = `g;x?y#s`       target = `http://a/b/c/g;x?y#s` ).
    assert_resolves( reference = ``              target = `http://a/b/c/d;p?q` ).
    assert_resolves( reference = `.`             target = `http://a/b/c/` ).
    assert_resolves( reference = `./`            target = `http://a/b/c/` ).
    assert_resolves( reference = `..`            target = `http://a/b/` ).
    assert_resolves( reference = `../`           target = `http://a/b/` ).
    assert_resolves( reference = `../g`          target = `http://a/b/g` ).
    assert_resolves( reference = `../..`         target = `http://a/` ).
    assert_resolves( reference = `../../`        target = `http://a/` ).
    assert_resolves( reference = `../../g`       target = `http://a/g` ).

  ENDMETHOD.

  METHOD rfc_abnormal.

    " RFC 3986, section 5.4.2
    assert_resolves( reference = `../../../g`    target = `http://a/g` ).
    assert_resolves( reference = `../../../../g` target = `http://a/g` ).
    assert_resolves( reference = `/./g`          target = `http://a/g` ).
    assert_resolves( reference = `/../g`         target = `http://a/g` ).
    assert_resolves( reference = `g.`            target = `http://a/b/c/g.` ).
    assert_resolves( reference = `.g`            target = `http://a/b/c/.g` ).
    assert_resolves( reference = `g..`           target = `http://a/b/c/g..` ).
    assert_resolves( reference = `..g`           target = `http://a/b/c/..g` ).
    assert_resolves( reference = `./../g`        target = `http://a/b/g` ).
    assert_resolves( reference = `./g/.`         target = `http://a/b/c/g/` ).
    assert_resolves( reference = `g/./h`         target = `http://a/b/c/g/h` ).
    assert_resolves( reference = `g/../h`        target = `http://a/b/c/h` ).
    assert_resolves( reference = `g;x=1/./y`     target = `http://a/b/c/g;x=1/y` ).
    assert_resolves( reference = `g;x=1/../y`    target = `http://a/b/c/y` ).

  ENDMETHOD.

  METHOD urn.

    cl_abap_unit_assert=>assert_equals(
      exp = `urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed#/$defs/bar`
      act = zabaputil_cl_util_jsch_uri=>resolve( base      = `urn:uuid:deadbeef-1234-ffff-ffff-4321feebdaed`
                                                 reference = `#/$defs/bar` ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = `https://example.com/schemas/address.json`
      act = zabaputil_cl_util_jsch_uri=>resolve( base      = `https://example.com/schemas/customer.json`
                                                 reference = `address.json` ) ).
    " no base: the reference stays as it is
    cl_abap_unit_assert=>assert_equals( exp = `#/$defs/a`
                                        act = zabaputil_cl_util_jsch_uri=>resolve( base      = ``
                                                                                   reference = `#/$defs/a` ) ).

  ENDMETHOD.

  METHOD fragment.

    cl_abap_unit_assert=>assert_equals( exp = `/$defs/b c`
                                        act = zabaputil_cl_util_jsch_uri=>fragment( `https://example.com/a.json#/$defs/b%20c` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `/€%`
                                        act = zabaputil_cl_util_jsch_uri=>fragment( `#/%E2%82%AC%` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `https://example.com/a.json`
                                        act = zabaputil_cl_util_jsch_uri=>without_fragment( `https://example.com/a.json#foo` ) ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = zabaputil_cl_util_jsch_uri=>fragment( `https://example.com/a.json` ) ).

  ENDMETHOD.

  METHOD percent_decode.

    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = zabaputil_cl_util_jsch_uri=>percent_decode( `ACME GmbH` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `a b/€`
                                        act = zabaputil_cl_util_jsch_uri=>percent_decode( `a%20b%2f%E2%82%ac` ) ).
    " a % without two hexadecimal digits stays
    cl_abap_unit_assert=>assert_equals( exp = `100%-%4`
                                        act = zabaputil_cl_util_jsch_uri=>percent_decode( `100%-%4` ) ).

    TRY.
        zabaputil_cl_util_jsch_uri=>percent_decode( `a%FFb` ).
        cl_abap_unit_assert=>fail( `bytes that are no UTF-8 were decoded` ).
      CATCH zabaputil_cx_util_jsch_error.
    ENDTRY.

  ENDMETHOD.

  METHOD parse.

    DATA ls_parts TYPE zabaputil_cl_util_jsch_uri=>ty_s_parts.
    ls_parts = zabaputil_cl_util_jsch_uri=>parse( `https://example.com:8080/a/b.json?x=1#/c` ).
    cl_abap_unit_assert=>assert_equals( exp = `https`
                                        act = ls_parts-scheme ).
    cl_abap_unit_assert=>assert_equals( exp = `example.com:8080`
                                        act = ls_parts-authority ).
    cl_abap_unit_assert=>assert_equals( exp = `/a/b.json`
                                        act = ls_parts-path ).
    cl_abap_unit_assert=>assert_equals( exp = `x=1`
                                        act = ls_parts-query ).
    cl_abap_unit_assert=>assert_equals( exp = `/c`
                                        act = ls_parts-fragment ).

    " a colon behind a slash is no scheme
    ls_parts = zabaputil_cl_util_jsch_uri=>parse( `a/b:c` ).
    cl_abap_unit_assert=>assert_initial( ls_parts-scheme ).

  ENDMETHOD.

ENDCLASS.
