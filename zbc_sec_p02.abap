*&---------------------------------------------------------------------*
*& Report ZBC_SEC_P02
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zbc_sec_p02 NO STANDARD PAGE HEADING.

PARAMETERS: p_app TYPE APB_LPD_APPL_ID.

START-OF-SELECTION.
  zbc_sec_cl11=>run(
    i_app_id = p_app ).
