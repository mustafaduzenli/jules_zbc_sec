*&---------------------------------------------------------------------*
*& Report ZBC_SEC_P01
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zbc_sec_p01 NO STANDARD PAGE HEADING.

PARAMETERS: p_app TYPE apb_lpd_appl_id.

START-OF-SELECTION.
  zbc_sec_cl10=>run(
    i_app_id = p_app ).
