CLASS zbc_sec_cl11 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CLASS-METHODS RUN
      IMPORTING
        I_APP_ID TYPE APB_LPD_APPL_ID OPTIONAL .
    CLASS-METHODS ON_GROUP_ADD .
    CLASS-METHODS ON_VALUE_ADD .

**************************************************************************
*   Private section of class.                                            *
**************************************************************************
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_group,
        app_id     TYPE APB_LPD_APPL_ID,
        key_group  TYPE ZBC_SEC_E03,
        created_at TYPE timestampl,
        created_by TYPE syuname,
        changed_at TYPE timestampl,
        changed_by TYPE syuname,
      END OF ty_group .
    TYPES:
      ty_group_tt TYPE STANDARD TABLE OF ty_group WITH DEFAULT KEY .

    CLASS-DATA GT_GROUP TYPE TY_GROUP_TT .
    CLASS-DATA GO_ALV TYPE REF TO CL_SALV_TABLE .

    CLASS-METHODS SELECT_GROUPS
      IMPORTING
        I_APP_ID TYPE APB_LPD_APPL_ID OPTIONAL .
    CLASS-METHODS DISPLAY_GROUP_ALV .

**************************************************************************
*   Protected section of class.                                          *
**************************************************************************


**************************************************************************
*   Types section of class.                                              *
**************************************************************************
*"* dummy include to reduce generation dependencies between
*"* class ZBC_SEC_CL11 and it's users.
*"* touched if any type reference has been changed


*Messages
*----------------------------------------------------------
*
* Message class: Hard coded
*   Group kaydı yok.
ENDCLASS.

* Local class for event handling
CLASS lcl_group_events DEFINITION.
  PUBLIC SECTION.
    METHODS on_user_command FOR EVENT added_function OF cl_salv_events
      IMPORTING e_salv_function.
ENDCLASS.

CLASS lcl_group_events IMPLEMENTATION.
  METHOD on_user_command.
    CASE e_salv_function.
      WHEN 'ADD_G'.
        zbc_sec_cl11=>on_group_add( ).
      WHEN 'ADD_V'.
        zbc_sec_cl11=>on_value_add( ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.


CLASS zbc_sec_cl11 IMPLEMENTATION.


  METHOD display_group_alv.

    DATA: lo_funcs  TYPE REF TO cl_salv_functions,
          lo_events TYPE REF TO cl_salv_events_table,
          lo_disp   TYPE REF TO cl_salv_display_settings.

    IF gt_group IS INITIAL.
      MESSAGE 'Group kaydı yok.' TYPE 'S'.
      RETURN.
    ENDIF.

    cl_salv_table=>factory(
      IMPORTING
        r_salv_table = go_alv
      CHANGING
        t_table      = gt_group ).

    lo_funcs = go_alv->get_functions( ).
    lo_funcs->set_all( abap_true ).

    lo_funcs->add_function(
      name     = 'ADD_G'
      text     = 'Grup Ekle'
      tooltip  = 'Yeni KEY_GROUP ekle'
      icon     = '@0V@'
      position = if_salv_c_function_position=>right_of_salv_functions ).

    lo_funcs->add_function(
      name     = 'ADD_V'
      text     = 'Key Ekle/Güncelle'
      tooltip  = 'Seçili group için key/value gir'
      icon     = '@0V@'
      position = if_salv_c_function_position=>right_of_salv_functions ).

    DATA lo_evt TYPE REF TO lcl_group_events.
    CREATE OBJECT lo_evt.
    lo_events = go_alv->get_event( ).
    SET HANDLER lo_evt->on_user_command FOR lo_events.

    lo_disp = go_alv->get_display_settings( ).
    lo_disp->set_striped_pattern( abap_true ).

    go_alv->display( ).

  ENDMETHOD.


  METHOD on_group_add.

    DATA: lt_fields TYPE STANDARD TABLE OF sval,
          ls_field  TYPE sval,
          lv_app    TYPE APB_LPD_APPL_ID,
          lv_group  TYPE ZBC_SEC_E03,
          lv_now    TYPE timestampl,
          ls_t10    TYPE zbc_sec_t10.

    " APP_ID
    ls_field-tabname   = 'ZBC_SEC_T10'.
    ls_field-fieldname = 'APP_ID'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    " KEY_GROUP
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_T10'.
    ls_field-fieldname = 'KEY_GROUP'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    CALL FUNCTION 'POPUP_GET_VALUES'
      EXPORTING
        popup_title = 'Yeni Key Group'
      TABLES
        fields      = lt_fields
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
        WHEN 'KEY_GROUP'.
          lv_group = ls_field-value.
      ENDCASE.
    ENDLOOP.

    IF lv_app IS INITIAL OR lv_group IS INITIAL.
      MESSAGE 'APP_ID ve KEY_GROUP zorunlu.' TYPE 'E'.
    ENDIF.

    GET TIME STAMP FIELD lv_now.

    CLEAR ls_t10.
    ls_t10-mandt      = sy-mandt.
    ls_t10-app_id     = lv_app.
    ls_t10-key_group  = lv_group.
    ls_t10-created_at = lv_now.
    ls_t10-created_by = sy-uname.
    ls_t10-changed_at = lv_now.
    ls_t10-changed_by = sy-uname.

    INSERT zbc_sec_t10 FROM ls_t10.
    COMMIT WORK.

    select_groups( ).
    IF go_alv IS BOUND.
      go_alv->refresh( ).
    ENDIF.

  ENDMETHOD.


  METHOD on_value_add.

    DATA: lo_sel    TYPE REF TO cl_salv_selections,
          lt_rows   TYPE salv_t_row,
          ls_row    TYPE INT4,
          ls_group  TYPE ty_group,
          lv_app    TYPE APB_LPD_APPL_ID,
          lv_group  TYPE ZBC_SEC_E03.

    " 1) ALV'den seçili group'u al
    IF go_alv IS NOT BOUND.
      RETURN.
    ENDIF.

    lo_sel = go_alv->get_selections( ).
    lt_rows = lo_sel->get_selected_rows( ).

    IF lt_rows IS INITIAL.
      MESSAGE 'Önce bir group seç.' TYPE 'S'.
      RETURN.
    ENDIF.

    READ TABLE lt_rows INTO ls_row INDEX 1.
    READ TABLE gt_group INTO ls_group INDEX ls_row.
    IF sy-subrc <> 0.
      MESSAGE 'Seçim okunamadı.' TYPE 'E'.
      RETURN.
    ENDIF.

    lv_app   = ls_group-app_id.
    lv_group = ls_group-key_group.

    " 2) Key/Value popup'u
    DATA: lt_fields TYPE STANDARD TABLE OF sval,
          ls_field  TYPE sval,
          lv_key    TYPE zbc_sec_e01,
          lv_val    TYPE string.

    CLEAR: lt_fields, lv_key, lv_val.

    " KEY_FIELD
    ls_field-tabname   = 'ZBC_SEC_T02'.
    ls_field-fieldname = 'KEY_FIELD'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    " VALUE
    CLEAR ls_field.
    ls_field-tabname   = 'ZBC_SEC_S01'. " generic structure; VALUE field'i var
    ls_field-fieldname = 'VALUE'.
    ls_field-field_obl = 'X'.
    APPEND ls_field TO lt_fields.

    CALL FUNCTION 'POPUP_GET_VALUES'
      EXPORTING
        popup_title = |Key/Value - { lv_app } / { lv_group }|
      TABLES
        fields      = lt_fields
      EXCEPTIONS
        error_in_fields = 1
        OTHERS          = 2.

    IF sy-subrc <> 0.
      MESSAGE 'İptal edildi.' TYPE 'S'.
      RETURN.
    ENDIF.

    LOOP AT lt_fields INTO ls_field.
      CASE ls_field-fieldname.
        WHEN 'KEY_FIELD'.
          lv_key = ls_field-value.
        WHEN 'VALUE'.
          lv_val = ls_field-value.
      ENDCASE.
    ENDLOOP.

    IF lv_key IS INITIAL OR lv_val IS INITIAL.
      MESSAGE 'KEY_FIELD ve VALUE zorunlu.' TYPE 'E'.
    ENDIF.

    " 3) Değeri CL02 üzerinden yaz
    zbc_sec_cl02=>set_value(
      i_app_id    = lv_app
      i_key_field = lv_key
      i_value     = lv_val
      i_key_group = lv_group ).

    COMMIT WORK.

  ENDMETHOD.


  METHOD run.

    " Buraya da istersen admin check için T03 + AUTHORITY-CHECK koyarsın
    select_groups( i_app_id = i_app_id ).
    display_group_alv( ).

  ENDMETHOD.


  METHOD select_groups.

    CLEAR gt_group.

    SELECT app_id,
           key_group,
           created_at,
           created_by,
           changed_at,
           changed_by
      FROM zbc_sec_t10
      INTO TABLE @gt_group
      .

    IF i_app_id IS NOT INITIAL.
      DELETE gt_group WHERE app_id <> i_app_id.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
