CLASS zbc_sec_cl02 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    " Değer yaz (UPsert)
    CLASS-METHODS set_value
      IMPORTING
        i_app_id    TYPE APB_LPD_APPL_ID
        i_key_field TYPE zbc_sec_e01
        i_value     TYPE string
        i_key_group TYPE zbc_sec_e03 OPTIONAL.

    " Değer oku
    CLASS-METHODS get_value
      IMPORTING
        i_app_id       TYPE APB_LPD_APPL_ID
        i_key_field    TYPE zbc_sec_e01
        i_key_group    TYPE zbc_sec_e03 OPTIONAL
      RETURNING
        VALUE(r_value) TYPE string.

    " Kaydı sil
    CLASS-METHODS delete_value
      IMPORTING
        i_app_id    TYPE APB_LPD_APPL_ID
        i_key_field TYPE zbc_sec_e01
        i_key_group TYPE zbc_sec_e03 OPTIONAL.


**************************************************************************
*   Private section of class.                                            *
**************************************************************************
  PRIVATE SECTION.

    CLASS-METHODS check_app
      IMPORTING
        i_app_id    TYPE APB_LPD_APPL_ID
      EXPORTING
        e_multi_grp TYPE boole_d
        e_group_fn  TYPE mdmgroupname.

    CLASS-METHODS get_key_def
      IMPORTING
        i_app_id    TYPE APB_LPD_APPL_ID
        i_key_field TYPE zbc_sec_e01
      EXPORTING
        e_encrypt   TYPE boole_d.


**************************************************************************
*   Protected section of class.                                          *
**************************************************************************
  PROTECTED SECTION.

ENDCLASS.



CLASS zbc_sec_cl02 IMPLEMENTATION.


  METHOD check_app.

    DATA ls_app TYPE zbc_sec_t01.

    SELECT SINGLE *
      INTO @ls_app
      FROM zbc_sec_t01
      WHERE app_id = @i_app_id.

    IF sy-subrc <> 0 OR ls_app-active <> 'X'.
      MESSAGE e001(zbc_sec_msg) WITH |Uygulama bulunamadı veya pasif: { i_app_id }|.
    ENDIF.

    e_multi_grp = ls_app-multi_grp.
    e_group_fn   = ls_app-group_fn.

  ENDMETHOD.


  METHOD delete_value.

    DATA: lv_is_multi TYPE boole_d,
          lv_grp_name TYPE mdmgroupname,
          lv_group    TYPE zbc_sec_e03.

    check_app(
      EXPORTING i_app_id       = i_app_id
      IMPORTING e_multi_grp = lv_is_multi
                e_group_fn   = lv_grp_name ).

    IF lv_is_multi = 'X'.
      IF i_key_group IS INITIAL.
        MESSAGE e001(zbc_sec_msg)
          WITH |{ i_app_id } için { lv_grp_name } (KEY_GROUP) zorunlu.| .
      ENDIF.
      lv_group = i_key_group.
    ELSE.
      lv_group = ''.
    ENDIF.

    DELETE FROM zbc_sec_t11
      WHERE app_id    = @i_app_id
        AND key_group = @lv_group
        AND key_field = @i_key_field.

    " İstersen, ilgili KEY_GROUP altında hiç kayıt kalmadıysa T10'dan da silebilirsin.

  ENDMETHOD.


  METHOD get_key_def.

    DATA ls_def TYPE zbc_sec_t02.

    SELECT SINGLE *
      INTO @ls_def
      FROM zbc_sec_t02
      WHERE app_id    = @i_app_id
        AND key_field = @i_key_field.

    IF sy-subrc <> 0.
      MESSAGE e001(zbc_sec_msg)
        WITH |APP_ID={ i_app_id } KEY_FIELD={ i_key_field } için tanım yok (T02).|.
    ENDIF.

    e_encrypt = ls_def-encrypt.

  ENDMETHOD.


  METHOD get_value.

    DATA: lv_is_multi TYPE boole_d,
          lv_grp_name TYPE mdmgroupname,
          lv_encrypt  TYPE boole_d,
          lv_group    TYPE zbc_sec_e03,
          ls_t11      TYPE zbc_sec_t11,
          lv_str      TYPE string.

    " 1) Uygulama kontrolü
    check_app(
      EXPORTING i_app_id       = i_app_id
      IMPORTING e_multi_grp = lv_is_multi
                e_group_fn   = lv_grp_name ).

    " 2) Key tanımı
    get_key_def(
      EXPORTING
        i_app_id    = i_app_id
        i_key_field = i_key_field
      IMPORTING
        e_encrypt   = lv_encrypt ).

    " 3) Key group belirle
    IF lv_is_multi = 'X'.
      IF i_key_group IS INITIAL.
        MESSAGE e001(zbc_sec_msg)
          WITH |{ i_app_id } için { lv_grp_name } (KEY_GROUP) zorunlu.| .
      ENDIF.
      lv_group = i_key_group.
    ELSE.
      lv_group = ''.
    ENDIF.

    " 4) T11'den oku
    SELECT SINGLE *
      INTO @ls_t11
      FROM zbc_sec_t11
      WHERE app_id    = @i_app_id
        AND key_group = @lv_group
        AND key_field = @i_key_field.

    IF sy-subrc <> 0.
      r_value = ''.
      RETURN.
    ENDIF.

    " 5) Decrypt / plaintext dönüştür
    IF lv_encrypt = 'X'.
      r_value = zbc_sec_cl01=>decrypt( ls_t11-key_value ).
    ELSE.
      DATA(lo_convert) = cl_abap_conv_in_ce=>create(  EXPORTING encoding = 'UTF-8' ).
      lo_convert->convert(
        EXPORTING
          input = ls_t11-key_value
        IMPORTING
          data  = lv_str ).
      r_value = lv_str.
    ENDIF.

  ENDMETHOD.


  METHOD set_value.

    DATA: lv_is_multi TYPE boole_d,
          lv_grp_name TYPE mdmgroupname,
          lv_encrypt  TYPE boole_d,
          lv_group    TYPE zbc_sec_e03,
          lv_now      TYPE timestamp,
          lv_xval     TYPE xstring,
          ls_t11      TYPE zbc_sec_t11,
          ls_t10      TYPE zbc_sec_t10.

    " 1) Uygulama aktif mi, multi-group mu?
*    PERFORM check_app USING i_app_id
*                      CHANGING lv_is_multi lv_grp_name.
    check_app(
      EXPORTING i_app_id    = i_app_id
      IMPORTING e_multi_grp = lv_is_multi
                e_group_fn  = lv_grp_name ).

    " 2) Key alanı tanımı
    get_key_def(
      EXPORTING
        i_app_id    = i_app_id
        i_key_field = i_key_field
      IMPORTING
        e_encrypt   = lv_encrypt ).

    " 3) Key group belirle
    IF lv_is_multi = 'X'.
      " Çoklu group: key_group zorunlu
      IF i_key_group IS INITIAL.
        MESSAGE e001(zbc_sec_msg)
          WITH |{ i_app_id } için { lv_grp_name } (KEY_GROUP) zorunlu.| .
      ENDIF.
      lv_group = i_key_group.
    ELSE.
      " Tekil: her zaman boş (global)
      lv_group = ''.   " global
    ENDIF.

    " 4) Değerin xstring hazırlanması (encrypt ya da plain)
    IF lv_encrypt = 'X'.
      lv_xval = zbc_sec_cl01=>encrypt( i_plain = i_value ).
      IF lv_xval IS INITIAL.
        MESSAGE e001(zbc_sec_msg) WITH 'Şifreleme başarısız, kayıt yapılmadı.'.
        RETURN.
      ENDIF.
    ELSE.
      " plain ama yine de UTF-8 xstring'e çeviriyoruz
      DATA(lo_convert) = cl_abap_conv_out_ce=>create(  EXPORTING encoding = 'UTF-8' ).
      lo_convert->convert(
        EXPORTING
          data   = i_value
        IMPORTING
          buffer = lv_xval ).
    ENDIF.

    GET TIME STAMP FIELD lv_now.

    " 5) T10'da group header yoksa yarat
    SELECT SINGLE *
      INTO @ls_t10
      FROM zbc_sec_t10
      WHERE app_id    = @i_app_id
        AND key_group = @lv_group.

    IF sy-subrc <> 0.
      CLEAR ls_t10.
      ls_t10-mandt      = sy-mandt.
      ls_t10-app_id     = i_app_id.
      ls_t10-key_group  = lv_group.
      ls_t10-created_at = lv_now.
      ls_t10-created_by = sy-uname.
      ls_t10-changed_at = lv_now.
      ls_t10-changed_by = sy-uname.
      INSERT zbc_sec_t10 FROM ls_t10.
    ELSE.
      ls_t10-changed_at = lv_now.
      ls_t10-changed_by = sy-uname.
      UPDATE zbc_sec_t10 FROM ls_t10.
    ENDIF.

    " 6) T11'de upsert
    SELECT SINGLE *
      INTO @ls_t11
      FROM zbc_sec_t11
      WHERE app_id    = @i_app_id
        AND key_group = @lv_group
        AND key_field = @i_key_field.

    IF sy-subrc = 0.
      ls_t11-key_value = lv_xval.
      UPDATE zbc_sec_t11 FROM ls_t11.
    ELSE.
      CLEAR ls_t11.
      ls_t11-mandt     = sy-mandt.
      ls_t11-app_id    = i_app_id.
      ls_t11-key_group = lv_group.
      ls_t11-key_field = i_key_field.
      ls_t11-key_value = lv_xval.
      INSERT zbc_sec_t11 FROM ls_t11.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
