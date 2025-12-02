CLASS zbc_sec_cl01 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    CLASS-METHODS encrypt
      IMPORTING
        i_plain            TYPE string
      RETURNING
        VALUE(r_encrypted) TYPE xstring.
    CLASS-METHODS decrypt
      IMPORTING
        i_encrypted    TYPE xstring
      RETURNING
        VALUE(r_plain) TYPE string.
    METHODS encrypt_old
      IMPORTING
        iv_text            TYPE string
      RETURNING
        VALUE(rv_encrypted) TYPE string .
    METHODS decrypt_old
      IMPORTING
        iv_encrypted       TYPE string
      RETURNING
        VALUE(rv_decrypted) TYPE string .

**************************************************************************
*   Private section of class.                                            *
**************************************************************************
  PRIVATE SECTION.
    CONSTANTS: c_key TYPE string VALUE '1234567890ABCDEF1234567890ABCDEF'. " 256-bit (32 karakter hex key)
    METHODS:
      generate_key RETURNING VALUE(rv_key) TYPE xstring,
      generate_iv RETURNING VALUE(rv_iv) TYPE xstring. " IV (Initialization Vector)

**************************************************************************
*   Protected section of class.                                          *
**************************************************************************
  PROTECTED SECTION.

ENDCLASS.



CLASS zbc_sec_cl01 IMPLEMENTATION.


  METHOD decrypt.
    DATA: lv_app TYPE ssfappl,
          lv_raw TYPE xstring,
          lv_str TYPE string.

    lv_app = 'ZSEC_STORE'.

    CALL FUNCTION 'SSFW_KRN_DEVELOPE'
      EXPORTING
        if_application = lv_app
        if_in          = i_encrypted
      IMPORTING
        of_out         = lv_raw
      EXCEPTIONS
        OTHERS         = 1.

    IF sy-subrc <> 0.
      MESSAGE e001(zbc_sec_msg) WITH 'Şifre çözme hatası (SSFW_KRN_DEVELOPE)' INTO lv_str.
      " Caller should handle empty return or we could raise exception if signature allowed
      RETURN.
    ENDIF.

    cl_abap_conv_in_ce=>create( EXPORTING encoding = 'UTF-8' )->convert(
                                EXPORTING input = lv_raw IMPORTING DATA = lv_str ).

    r_plain = lv_str.
  ENDMETHOD.


  METHOD decrypt_old.
    " Implementation for decrypt_old (stub as it was not provided in detail or required by prompt)
    " Assuming AES implementation logic was intended here in legacy code
  ENDMETHOD.


  METHOD encrypt.
    DATA: lv_raw    TYPE xstring,
          lv_app    TYPE ssfappl,
          lv_result TYPE xstring.

    DATA(lo_convert) = cl_abap_conv_out_ce=>create(  EXPORTING encoding = 'UTF-8' ).
    lo_convert->convert(
      EXPORTING
        data   = i_plain
      IMPORTING
        buffer = lv_raw ).
*    cl_abap_conv_out_ce=>create( EXPORTING encoding = 'UTF-8' )->convert( EXPORTING data = i_plain IMPORTING BUFFER = lv_raw ).

    lv_app = 'ZSEC_STORE'.  " SSFA'de tanımlı SSF application
    " lv_app = 'ELEARN'.  " SSFA'de tanımlı SSF application

    CALL FUNCTION 'SSFW_KRN_ENVELOPE'
      EXPORTING
        if_application = lv_app
        if_in          = lv_raw
      IMPORTING
        of_out         = lv_result
      EXCEPTIONS
        OTHERS         = 1.

    IF sy-subrc <> 0.
      DATA lv_dummy TYPE string.
      MESSAGE e001(zbc_sec_msg) WITH 'Şifreleme hatası (SSFW_KRN_ENVELOPE)' INTO lv_dummy.
      " Returning empty result to signal failure since method signature is fixed
      RETURN.
    ENDIF.

    r_encrypted = lv_result.

  ENDMETHOD.


  METHOD encrypt_old.
    " Implementation for encrypt_old (stub)
  ENDMETHOD.


  METHOD generate_iv.
    " IV (Initialization Vector) oluşturma (16 byte = 128 bit)
    DATA lv_iv_raw TYPE string VALUE '1234567890ABCDEF'.
    CALL FUNCTION 'SCMS_STRING_TO_XSTRING'
      EXPORTING
        text   = lv_iv_raw
      IMPORTING
        buffer = rv_iv.
  ENDMETHOD.


  METHOD generate_key.
    " Anahtar oluşturma (256-bit AES için 32 byte)
    DATA lv_key_raw TYPE string.
    lv_key_raw = c_key.
    CALL FUNCTION 'SCMS_STRING_TO_XSTRING'
      EXPORTING
        text   = lv_key_raw
      IMPORTING
        buffer = rv_key.
  ENDMETHOD.

ENDCLASS.
