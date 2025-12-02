CLASS zbc_sec_cl10 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CLASS-METHODS RUN
      IMPORTING
        I_APP_ID TYPE APB_LPD_APPL_ID OPTIONAL .
    CLASS-METHODS ON_APP_ADD .
    CLASS-METHODS ON_APP_KEYS .

**************************************************************************
*   Private section of class.                                            *
**************************************************************************
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_app,
        app_id   TYPE apb_lpd_appl_id,
        modul    TYPE zbc_sec_e03,
        owner    TYPE syuname,
        active   TYPE boole_d,
        group_fn TYPE mdmgroupname,
        is_multi TYPE boole_d,
        remark   TYPE mdmgroupname,
      END OF ty_app .
    TYPES:
      ty_app_tt TYPE STANDARD TABLE OF ty_app WITH DEFAULT KEY .

    CLASS-DATA GT_APP TYPE TY_APP_TT .
    CLASS-DATA GO_ALV TYPE REF TO CL_SALV_TABLE .

    CLASS-METHODS SELECT_APPS
      IMPORTING
        I_APP_ID TYPE APB_LPD_APPL_ID OPTIONAL .
    CLASS-METHODS DISPLAY_APP_ALV .

**************************************************************************
*   Protected section of class.                                          *
**************************************************************************


**************************************************************************
*   Types section of class.                                              *
**************************************************************************
*"* dummy include to reduce generation dependencies between
*"* class ZBC_SEC_CL10 and it's users.
*"* touched if any type reference has been changed


*Messages
*----------------------------------------------------------
*
* Message class: Hard coded
*   Uygulama kaydı yok.
ENDCLASS.

* Local class for event handling
CLASS lcl_app_events DEFINITION.
  PUBLIC SECTION.
    METHODS on_user_command FOR EVENT added_function OF cl_salv_events
      IMPORTING e_salv_function.
ENDCLASS.

CLASS lcl_app_events IMPLEMENTATION.
  METHOD on_user_command.
    CASE e_salv_function.
      WHEN 'ADD_APP'.
        zbc_sec_cl10=>on_app_add( ).
      WHEN 'APP_KEYS'.
        zbc_sec_cl10=>on_app_keys( ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.


CLASS zbc_sec_cl10 IMPLEMENTATION.


  METHOD display_app_alv.

    DATA: lo_funcs  TYPE REF TO cl_salv_functions,
          lo_events TYPE REF TO cl_salv_events_table,
          lo_disp   TYPE REF TO cl_salv_display_settings.

    IF gt_app IS INITIAL.
      MESSAGE 'Uygulama kaydı yok.' TYPE 'S'.
      RETURN.
    ENDIF.

    cl_salv_table=>factory(
      IMPORTING
        r_salv_table = go_alv
      CHANGING
        t_table      = gt_app ).

    lo_funcs = go_alv->get_functions( ).
    lo_funcs->set_all( abap_true ).

    lo_funcs->add_function(
      name     = 'ADD_APP'
      text     = 'Uyg.Ekle'
      tooltip  = 'Yeni uygulama ekle'
      icon     = '@0V@'
      position = if_salv_c_function_position=>right_of_salv_functions ).

    lo_funcs->add_function(
      name     = 'APP_KEYS'
      text     = 'Key Tanımları'
      tooltip  = 'Seçili uygulama için Key alanlarını tanımla'
      icon     = '@0V@'
      position = if_salv_c_function_position=>right_of_salv_functions ).

    " Event handler'ı global sınıf üzerinden bağlamak için local handler tanımlayacağız
    DATA lo_evt TYPE REF TO lcl_app_events.

    CREATE OBJECT lo_evt.
    lo_events = go_alv->get_event( ).
    SET HANDLER lo_evt->on_user_command FOR lo_events.

    lo_disp = go_alv->get_display_settings( ).
    lo_disp->set_striped_pattern( abap_true ).

    go_alv->display( ).

  ENDMETHOD.


  METHOD on_app_add.

    DATA: lt_fields TYPE STANDARD TABLE OF sval,
          ls_field  TYPE sval,
          lv_app    TYPE zbc_sec_e02,
          lv_mod    TYPE zbc_sec_e03,
          lv_owner  TYPE syuname,
          lv_rem    TYPE MDMGROUPNAME,
          lv_grp    TYPE MDMGROUPNAME,
          lv_multi  TYPE boole_d,
          lv_active TYPE boole_d,
          lv_now    TYPE timestampl,
          ls_t01    TYPE zbc_sec_t01.

    CLEAR: lt_fields, lv_app, lv_mod, lv_owner, lv_rem, lv_grp, lv_multi, lv_active.

    " APP_ID
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'APP_ID'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    " MODULE
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'MODUL'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    " OWNER
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'OWNER'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    " ACTIVE
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'ACTIVE'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    " MULTI_GRP
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'MULTI_GRP'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    " GROUP_FN
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'GROUP_FN'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    " REMARK
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T01'.
    ls_field-fieldname = 'REMARK'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    CALL FUNCTION 'POPUP_GET_VALUES'
      EXPORTING
        popup_title     = 'Yeni Uygulama'
      TABLES
        fields          = lt_fields
      EXCEPTIONS
        error_in_fields = 1
        OTHERS          = 2.

    IF sy-subrc <> 0.
      MESSAGE 'İptal edildi.' TYPE 'S'.
      RETURN.
    ENDIF.

    LOOP AT lt_fields INTO ls_field.
      CASE ls_field-fieldname.
        WHEN 'APP_ID'.
          lv_app = ls_field-value.
        WHEN 'MODUL'.
          lv_mod = ls_field-value.
        WHEN 'OWNER'.
          lv_owner = ls_field-value.
        WHEN 'ACTIVE'.
          lv_active = ls_field-value.
        WHEN 'MULTI_GRP'.
          lv_multi = ls_field-value.
        WHEN 'GROUP_FN'.
          lv_grp = ls_field-value.
        WHEN 'REMARK'.
          lv_rem = ls_field-value.
      ENDCASE.
    ENDLOOP.

    IF lv_app IS INITIAL OR lv_mod IS INITIAL.
      MESSAGE 'APP_ID ve MODUL zorunlu.' TYPE 'E'.
    ENDIF.

    GET TIME STAMP FIELD lv_now.

    CLEAR ls_t01.
    ls_t01-mandt        = sy-mandt.
    ls_t01-app_id       = lv_app.
    ls_t01-modul        = lv_mod.
    ls_t01-owner        = COND #( WHEN lv_owner IS INITIAL THEN sy-uname ELSE lv_owner ).
    ls_t01-active       = COND #( WHEN lv_active IS INITIAL THEN 'X' ELSE lv_active ).
    ls_t01-multi_grp    = lv_multi.
    ls_t01-group_fn     = lv_grp.
    ls_t01-remark       = lv_rem.
    ls_t01-created_at   = lv_now.
    ls_t01-created_by   = sy-uname.
    ls_t01-changed_at   = lv_now.
    ls_t01-changed_by   = sy-uname.

    INSERT zbc_sec_t01 FROM ls_t01.
    COMMIT WORK.

    " Yeniden yükle
    select_apps( ).
    IF go_alv IS BOUND.
      go_alv->refresh( ).
    ENDIF.

  ENDMETHOD.


  METHOD on_app_keys.
    " 1) ALV'den seçili satırı al
    DATA: lo_sel    TYPE REF TO cl_salv_selections,
          lt_rows   TYPE salv_t_row,
          ls_row    TYPE INT4,
          ls_app    TYPE ty_app.

    IF go_alv IS NOT BOUND.
      RETURN.
    ENDIF.

    lo_sel = go_alv->get_selections( ).
    lt_rows = lo_sel->get_selected_rows( ).

    IF lt_rows IS INITIAL.
      MESSAGE 'Lütfen önce bir uygulama seçin.' TYPE 'S'.
      RETURN.
    ENDIF.

    READ TABLE lt_rows INTO ls_row INDEX 1.
    READ TABLE gt_app INTO ls_app INDEX ls_row.

    " 2) Popup ile Key bilgilerini al (T02)
    DATA: lt_fields TYPE STANDARD TABLE OF sval,
          ls_field  TYPE sval,
          lv_key    TYPE zbc_sec_e01,
          lv_enc    TYPE boole_d,
          lv_rem    TYPE char60,
          lv_act    TYPE boole_d.

    CLEAR lt_fields.

    " KEY_FIELD
    ls_field-tabname   = 'ZBC_SEC_T02'.
    ls_field-fieldname = 'KEY_FIELD'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    " ENCRYPT
    ls_field-tabname   = 'ZBC_SEC_T02'.
    ls_field-fieldname = 'ENCRYPT'.
    ls_field-field_obl = ''.
    ls_field-value     = 'X'. " Default şifreli
    APPEND ls_field TO lt_fields.

    " ACTIVE
    ls_field-tabname   = 'ZBC_SEC_T02'.
    ls_field-fieldname = 'ACTIVE'.
    ls_field-field_obl = ''.
    ls_field-value     = 'X'.
    APPEND ls_field TO lt_fields.

    " REMARK
    ls_field-tabname   = 'ZBC_SEC_T02'.
    ls_field-fieldname = 'REMARK'.
    ls_field-field_obl = ''.
    APPEND ls_field TO lt_fields.

    CALL FUNCTION 'POPUP_GET_VALUES'
      EXPORTING
        popup_title = |Key Ekle: { ls_app-app_id }|
      TABLES
        fields      = lt_fields
      EXCEPTIONS
        OTHERS      = 1.

    IF sy-subrc <> 0.
      MESSAGE 'İşlem iptal edildi.' TYPE 'S'.
      RETURN.
    ENDIF.

    LOOP AT lt_fields INTO ls_field.
      CASE ls_field-fieldname.
        WHEN 'KEY_FIELD'. lv_key = ls_field-value.
        WHEN 'ENCRYPT'.   lv_enc = ls_field-value.
        WHEN 'ACTIVE'.    lv_act = ls_field-value.
        WHEN 'REMARK'.    lv_rem = ls_field-value.
      ENDCASE.
    ENDLOOP.

    IF lv_key IS INITIAL.
      MESSAGE 'Key alanı boş olamaz.' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    " 3) T02'ye Kaydet
    DATA: ls_t02 TYPE zbc_sec_t02,
          lv_now TYPE timestamp.

    GET TIME STAMP FIELD lv_now.

    ls_t02-mandt      = sy-mandt.
    ls_t02-app_id     = ls_app-app_id.
    ls_t02-key_field  = lv_key.
    ls_t02-encrypt    = lv_enc.
    ls_t02-active     = lv_act.
    ls_t02-remark     = lv_rem.
    ls_t02-created_at = lv_now.
    ls_t02-created_by = sy-uname.
    ls_t02-changed_at = lv_now.
    ls_t02-changed_by = sy-uname.

    MODIFY zbc_sec_t02 FROM ls_t02.
    COMMIT WORK.

    MESSAGE |Key { lv_key } başarıyla eklendi/güncellendi.| TYPE 'S'.

  ENDMETHOD.


  METHOD run.

*    PERFORM check_admin_auth. " istersen T03+AUTHORITY-CHECK

    select_apps( i_app_id = i_app_id ).
    display_app_alv( ).

  ENDMETHOD.


  METHOD select_apps.

    CLEAR gt_app.

    SELECT app_id,
           modul,
           owner,
           active,
           group_fn,
           multi_grp AS is_multi,
           remark
      FROM zbc_sec_t01
      INTO CORRESPONDING FIELDS OF TABLE @gt_app.

    IF i_app_id IS NOT INITIAL.
      DELETE gt_app WHERE app_id <> i_app_id.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
